import 'dart:convert';

import 'package:drift/drift.dart';
// ignore: experimental_member_use
import 'package:drift/extensions/json1.dart';
import 'package:ficshelf/database/database.dart';
import 'package:ficshelf/database/fics_table.dart';
import 'package:ficshelf/database/shelves_table.dart';
import 'package:ficshelf/models/read_status.dart';
import 'package:ficshelf/routes/fics/library/models/search_criteria.dart';
import 'package:ficshelf/utils/convert_extension.dart';
import 'package:injectable/injectable.dart';
import 'package:uuid/uuid.dart';

part 'fics_dao.g.dart';

@singleton
@DriftAccessor(tables: [Fics, FicShelves])
class FicsDao extends DatabaseAccessor<Database> with _$FicsDaoMixin {
  FicsDao(super.attachedDatabase);

  Future<Fic> createFic(Insertable<Fic> fic) {
    return into(fics).insertReturning(fic);
  }

  Selectable<Fic> searchFics({
    required SearchCriteria criteria,
    required String sortField,
    required String sortDirection,
    required int pageKey,
    required int pageSize,
  }) {
    final dbQuery = select(fics).join([]);

    dbQuery.where(fics.isDeleted.equals(false));

    if (criteria.shelfId != null) {
      dbQuery.join([innerJoin(ficShelves, ficShelves.ficId.equalsExp(fics.id))]);
      dbQuery.where(ficShelves.shelfId.equals(criteria.shelfId!));
    }

    dbQuery.limit(pageSize, offset: (pageKey - 1) * pageSize);
    dbQuery.orderBy([
      OrderingTerm(
        expression: fics.columnsByName[sortField]!,
        mode: sortDirection == 'desc' ? OrderingMode.desc : OrderingMode.asc,
      ),
    ]);

    if (criteria.query != null && criteria.query!.isNotEmpty) {
      dbQuery.where(
        Expression.or([
          fics.title.contains(criteria.query!),
          fics.author.contains(criteria.query!),
          fics.description.contains(criteria.query!),
          existsQuery(
            select(fics.tags.jsonEach(this))
              ..where((tags) => tags.value.cast<String>().contains(criteria.query!)),
          ),
        ]),
      );
    }

    if (criteria.readStatus != null && criteria.readStatus != ReadStatus.all.value) {
      dbQuery.where(fics.readStatus.equals(criteria.readStatus!));
    }

    if (criteria.ratingMin != null && criteria.ratingMin! > 0) {
      dbQuery.where(fics.rating.isBiggerOrEqualValue(criteria.ratingMin!));
    }

    if (criteria.addedAtFrom != null) {
      dbQuery.where(fics.addedAt.isBiggerOrEqualValue(criteria.addedAtFrom!.toUtc()));
    }

    if (criteria.addedAtTo != null) {
      dbQuery.where(fics.addedAt.isSmallerOrEqualValue(criteria.addedAtTo!.toUtc()));
    }

    if (criteria.wordsMin != null) {
      dbQuery.where(fics.words.isBiggerOrEqualValue(criteria.wordsMin!));
    }

    if (criteria.wordsMax != null) {
      dbQuery.where(fics.words.isSmallerOrEqualValue(criteria.wordsMax!));
    }

    return dbQuery.map((row) => row.readTable(fics));
  }

  Selectable<Fic> getFic(String id) {
    return (select(fics)
      ..where((fics) => fics.id.equals(id))
      ..limit(1));
  }

  Selectable<Fic> getCurrentlyReading(int limit) {
    return (select(fics)
      ..where((fics) => fics.isDeleted.equals(false))
      ..where((fics) => fics.readStatus.equals(ReadStatus.reading.value))
      ..limit(limit));
  }

  Selectable<Fic> getRecentlyFinished(int limit) {
    return (select(fics)
      ..where((fics) => fics.isDeleted.equals(false))
      ..where((fics) => fics.readStatus.equals(ReadStatus.finished.value))
      ..orderBy([(fics) => OrderingTerm.desc(fics.finishedAt)])
      ..limit(limit));
  }

  Selectable<Fic> getLatestUnread(int limit) {
    return (select(fics)
      ..where((fics) => fics.isDeleted.equals(false))
      ..where((fics) => fics.readStatus.equals(ReadStatus.unread.value))
      ..orderBy([(fics) => OrderingTerm.desc(fics.addedAt)])
      ..limit(limit));
  }

  Selectable<Fic> getDeleted() {
    return (select(fics)..where((fics) => fics.isDeleted.equals(true)));
  }

  Selectable<int> _getAggregateCount({
    required Expression<int> aggregate,
    DateTime? startDate,
    DateTime? endDate,
  }) {
    final query = selectOnly(fics)
      ..addColumns([aggregate])
      ..where(fics.isDeleted.equals(false))
      ..where(fics.readStatus.equals(ReadStatus.finished.value));

    if (startDate != null) {
      query.where(fics.finishedAt.isBiggerOrEqualValue(startDate.toUtc()));
    }

    if (endDate != null) {
      query.where(fics.finishedAt.isSmallerOrEqualValue(endDate.toUtc()));
    }

    return query.map((row) => row.read(aggregate) ?? 0);
  }

  Selectable<int> getUniqueAuthorCount({DateTime? startDate, DateTime? endDate}) {
    return _getAggregateCount(
      aggregate: fics.author.count(distinct: true),
      startDate: startDate,
      endDate: endDate,
    );
  }

  Selectable<int> getReadCount({DateTime? startDate, DateTime? endDate}) {
    return _getAggregateCount(aggregate: fics.id.count(), startDate: startDate, endDate: endDate);
  }

  Selectable<int> getWordsRead({DateTime? startDate, DateTime? endDate}) {
    return _getAggregateCount(aggregate: fics.words.sum(), startDate: startDate, endDate: endDate);
  }

  Selectable<int> getFicCount() {
    final ficCount = fics.id.count();

    final query = selectOnly(fics)..addColumns([ficCount]);

    return query.map((row) => row.read(ficCount) ?? 0);
  }

  Selectable<Fic?> getFicForSource(String source) {
    return (select(fics)
      ..where((fics) => fics.isDeleted.equals(false))
      ..where((fics) => fics.source.equals(source)));
  }

  Future<Fic?> updateFic(FicsCompanion fic) {
    return (update(fics)..where((fics) => fics.id.equals(fic.id.value)))
        .writeReturning(fic.copyWith(modifiedAt: Value(DateTime.now().toUtc())))
        .then((updated) => updated.firstOrNull);
  }

  Future<Fic?> updateRating(String id, int? rating) async {
    return (update(fics)..where((fics) => fics.id.equals(id)))
        .writeReturning(
          FicsCompanion(rating: Value(rating), modifiedAt: Value(DateTime.now().toUtc())),
        )
        .then((updated) => updated.firstOrNull);
  }

  Future<Fic?> updateReadStatus(
    String id,
    ReadStatus status, {
    DateTime? finishedAt,
    int? readChapter,
  }) async {
    return (update(fics)..where((fics) => fics.id.equals(id)))
        .writeReturning(
          FicsCompanion(
            readStatus: Value(status),
            finishedAt: Value(finishedAt?.toUtc()),
            readChapter: Value(readChapter),
            modifiedAt: Value(DateTime.now().toUtc()),
          ),
        )
        .then((updated) => updated.firstOrNull);
  }

  Future<Fic?> updateReadChapter(String id, int readChapter) async {
    return (update(fics)..where((fics) => fics.id.equals(id)))
        .writeReturning(
          FicsCompanion(readChapter: Value(readChapter), modifiedAt: Value(DateTime.now().toUtc())),
        )
        .then((updated) => updated.firstOrNull);
  }

  Future<Fic?> updateFinishedAt(String id, DateTime? finishedAt) async {
    return (update(fics)..where((fics) => fics.id.equals(id)))
        .writeReturning(
          FicsCompanion(
            finishedAt: Value(finishedAt?.toUtc()),
            modifiedAt: Value(DateTime.now().toUtc()),
          ),
        )
        .then((updated) => updated.firstOrNull);
  }

  Future<Fic?> deleteFic(String id) async {
    return (update(fics)..where((fics) => fics.id.equals(id)))
        .writeReturning(
          FicsCompanion(isDeleted: const Value(true), modifiedAt: Value(DateTime.now().toUtc())),
        )
        .then((updated) => updated.firstOrNull);
  }

  Future<Fic?> permanentlyDeleteFic(String id) {
    return (delete(
      fics,
    )..where((fics) => fics.id.equals(id))).goAndReturn().then((deleted) => deleted.firstOrNull);
  }

  Future<List<Fic>> permanentlyDeleteAllDeleted() {
    return (delete(fics)..where((fics) => fics.isDeleted.equals(true))).goAndReturn();
  }

  Future<Fic?> restoreFic(String id) async {
    return (update(fics)..where((fics) => fics.id.equals(id)))
        .writeReturning(
          FicsCompanion(isDeleted: const Value(false), modifiedAt: Value(DateTime.now().toUtc())),
        )
        .then((updated) => updated.firstOrNull);
  }

  Future<List<Fic>> restoreAllDeleted() {
    return (update(fics)..where((fics) => fics.isDeleted.equals(true))).writeReturning(
      FicsCompanion(isDeleted: const Value(false), modifiedAt: Value(DateTime.now().toUtc())),
    );
  }

  /* import/Export */
  Future<void> importFics(List<Map<String, dynamic>> json) async {
    await batch((batch) {
      batch.insertAll(
        fics,
        json.map(
          (map) => Fic.fromJson({
            ...map,
            "id": map["id"] is String && Uuid.isValidUUID(fromString: map["id"])
                ? map["id"]
                : const Uuid().v4(),
            "tags":
                (map["tags"] as List<dynamic>?)?.convert(
                  (tags) => jsonEncode(tags.cast<String>()),
                ) ??
                '[]',
            "added_at": map["added_at"] ?? DateTime.now().toUtc().toIso8601String(),
            "modified_at": DateTime.now().toUtc().toIso8601String(),
            "is_deleted": switch (map['is_deleted']) {
              0 => false,
              1 => true,
              true => true,
              false => false,
              _ => false,
            },
          }),
        ),
        mode: .insertOrReplace,
      );
    });
  }

  Future<List<Map<String, dynamic>>> exportFics() async {
    return select(fics)
        .map((row) => row.toJson()..remove("id"))
        .map((row) => row..["tags"] = jsonDecode(row["tags"]) as List<dynamic>)
        .get();
  }

  Future<void> deleteAllFics() async {
    await delete(fics).go();
  }

  Future<Map<String, int>> getTagWordCloud() async {
    final query = customSelect(
      '''
      SELECT json_each.value AS tag, COUNT(*) AS count
      FROM fics, json_each(fics.tags)
      WHERE fics.is_deleted = 0
      GROUP BY json_each.value
      ORDER BY count DESC
      LIMIT 100
    ''',
      readsFrom: {fics},
    );

    final result = await query.get();

    final map = <String, int>{};
    for (final row in result) {
      final tag = row.read<String>('tag');
      final count = row.read<int>('count');
      map[tag] = count;
    }
    return map;
  }

  Future<void> triggerRefresh() async {
    db.notifyUpdates({.onTable(fics, kind: .update)});
  }
}
