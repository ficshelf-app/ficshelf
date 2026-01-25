import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:drift/extensions/json1.dart';
import 'package:ficshelf/database/database.dart';
import 'package:ficshelf/database/fics_table.dart';
import 'package:ficshelf/models/enums.dart';
import 'package:ficshelf/models/search_criteria.dart';
import 'package:uuid/uuid.dart';
import 'package:ficshelf/utils/convert_extension.dart';

part 'fics_dao.g.dart';

@DriftAccessor(tables: [Fics])
class FicsDao extends DatabaseAccessor<Database> with _$FicsDaoMixin {
  FicsDao(super.attachedDatabase);

  Future<Fic> createFic(Insertable<Fic> fic) {
    return into(fics).insertReturning(fic);
  }

  Future<List<Fic>> searchFics({
    required SearchCriteria criteria,
    required SortField sortField,
    required String sortDirection,
    required int pageKey,
    required int pageSize,
  }) {
    final query = select(fics)
      ..where((fics) => fics.isDeleted.equals(false))
      ..limit(pageSize, offset: pageKey);

    if (criteria.readStatus != null && criteria.readStatus != ReadStatus.all.value) {
      query.where((fics) => fics.readStatus.equals(criteria.readStatus!));
    }

    if (criteria.ratingMin != null) {
      query.where((fics) => fics.rating.isBiggerOrEqualValue(criteria.ratingMin!));
    }

    if (criteria.addedAtFrom != null) {
      query.where((fics) => fics.addedAt.isBiggerOrEqualValue(criteria.addedAtFrom!));
    }

    if (criteria.addedAtTo != null) {
      query.where((fics) => fics.addedAt.isSmallerOrEqualValue(criteria.addedAtTo!));
    }

    if (criteria.titleQueries.isNotEmpty) {
      query.where(
        (fics) => Expression.or([
          for (final titleQuery in criteria.titleQueries) fics.title.contains(titleQuery),
        ]),
      );
    }

    if (criteria.authorQueries.isNotEmpty) {
      final authorQueries = criteria.authorQueries;
      query.where(
        (fics) => Expression.or([
          for (final authorQuery in authorQueries) fics.author.contains(authorQuery),
        ]),
      );
    }

    if (criteria.descriptionQueries.isNotEmpty) {
      final descriptionQueries = criteria.descriptionQueries;
      query.where(
        (fics) => Expression.or([
          for (final descriptionQuery in descriptionQueries)
            fics.description.contains(descriptionQuery),
        ]),
      );
    }

    if (criteria.tagQueries.isNotEmpty) {
      query.where(
        (fics) => Expression.or([
          for (final tagQuery in criteria.tagQueries)
            existsQuery(
              select(fics.tags.jsonEach(this))
                ..where((tags) => tags.value.cast<String>().contains(tagQuery)),
            ),
        ]),
      );
    }

    query.orderBy([
      (t) => OrderingTerm(
        expression: fics.columnsByName[sortField.value]!,
        mode: sortDirection == 'desc' ? OrderingMode.desc : OrderingMode.asc,
      ),
    ]);

    return query.get();
  }

  Future<Fic> getFic(String id) {
    return (select(fics)..where((fics) => fics.id.equals(id))).getSingle();
  }

  Future<List<Fic>> getCurrentlyReading(int limit) {
    return (select(fics)
          ..where((fics) => fics.isDeleted.equals(false))
          ..where((fics) => fics.readStatus.equals(ReadStatus.reading.value))
          ..limit(limit))
        .get();
  }

  Future<List<Fic>> getRecentlyFinished(int limit) {
    return (select(fics)
          ..where((fics) => fics.isDeleted.equals(false))
          ..where((fics) => fics.readStatus.equals(ReadStatus.finished.value))
          ..orderBy([(fics) => OrderingTerm.desc(fics.finishedAt)])
          ..limit(limit))
        .get();
  }

  Future<List<Fic>> getLatestUnread(int limit) {
    return (select(fics)
          ..where((fics) => fics.isDeleted.equals(false))
          ..where((fics) => fics.readStatus.equals(ReadStatus.unread.value))
          ..orderBy([(fics) => OrderingTerm.desc(fics.addedAt)])
          ..limit(limit))
        .get();
  }

  Future<List<Fic>> getDeleted(int limit) {
    return (select(fics)..where((fics) => fics.isDeleted.equals(true))).get();
  }

  Future<int> getUniqueAuthorCount({DateTime? startDate, DateTime? endDate}) async {
    final distinctAuthorCount = fics.author.count(distinct: true);

    final query = selectOnly(fics)
      ..addColumns([distinctAuthorCount])
      ..where(fics.isDeleted.equals(false))
      ..where(fics.readStatus.equals(ReadStatus.finished.value));

    if (startDate != null) {
      query.where(fics.finishedAt.isBiggerOrEqualValue(startDate));
    }

    if (endDate != null) {
      query.where(fics.finishedAt.isSmallerOrEqualValue(endDate));
    }

    return await query.map((row) => row.read(distinctAuthorCount)).getSingle() ?? 0;
  }

  Future<int> getReadCount({DateTime? startDate, DateTime? endDate}) async {
    final readCount = fics.id.count();

    final query = selectOnly(fics)
      ..addColumns([readCount])
      ..where(fics.isDeleted.equals(false))
      ..where(fics.readStatus.equals(ReadStatus.finished.value));

    if (startDate != null) {
      query.where(fics.finishedAt.isBiggerOrEqualValue(startDate));
    }

    if (endDate != null) {
      query.where(fics.finishedAt.isSmallerOrEqualValue(endDate));
    }

    return await query.map((row) => row.read(readCount)).getSingle() ?? 0;
  }

  Future<int> getWordsRead({DateTime? startDate, DateTime? endDate}) async {
    final wordsRead = fics.words.sum();

    final query = selectOnly(fics)
      ..addColumns([wordsRead])
      ..where(fics.isDeleted.equals(false))
      ..where(fics.readStatus.equals(ReadStatus.finished.value));

    if (startDate != null) {
      query.where(fics.finishedAt.isBiggerOrEqualValue(startDate));
    }

    if (endDate != null) {
      query.where(fics.finishedAt.isSmallerOrEqualValue(endDate));
    }

    return await query.map((row) => row.read(wordsRead)).getSingle() ?? 0;
  }

  Future<int> getFicCount() async {
    final ficCount = fics.id.count();

    final query = selectOnly(fics)
      ..addColumns([ficCount])
      ..where(fics.isDeleted.equals(false));

    return await query.map((row) => row.read(ficCount)).getSingle() ?? 0;
  }

  Future<Fic?> getFicForSource(String source) async {
    return (select(fics)
          ..where((fics) => fics.isDeleted.equals(false))
          ..where((fics) => fics.source.equals(source)))
        .getSingleOrNull();
  }

  Future<void> updateFic(FicsCompanion fic) {
    return (update(fics)..where((fics) => fics.id.equals(fic.id.value)))
        .writeReturning(fic.copyWith(modifiedAt: Value(DateTime.now())))
        .then((updated) => updated.first);
  }

  Future<Fic> updateRating(String id, int? rating) async {
    return (update(fics)..where((fics) => fics.id.equals(id)))
        .writeReturning(FicsCompanion(rating: Value(rating), modifiedAt: Value(DateTime.now())))
        .then((updated) => updated.first);
  }

  Future<Fic> updateReadStatus(
    String id,
    ReadStatus status, {
    DateTime? finishedAt,
    int? readChapter,
  }) async {
    return (update(fics)..where((fics) => fics.id.equals(id)))
        .writeReturning(
          FicsCompanion(
            readStatus: Value(status),
            finishedAt: Value(finishedAt),
            readChapter: Value(readChapter),
            modifiedAt: Value(DateTime.now()),
          ),
        )
        .then((updated) => updated.first);
  }

  Future<Fic> updateReadChapter(String id, int readChapter) async {
    return (update(fics)..where((fics) => fics.id.equals(id)))
        .writeReturning(
          FicsCompanion(readChapter: Value(readChapter), modifiedAt: Value(DateTime.now())),
        )
        .then((updated) => updated.first);
  }

  Future<Fic> updateFinishedAt(String id, DateTime? finishedAt) async {
    return (update(fics)..where((fics) => fics.id.equals(id)))
        .writeReturning(
          FicsCompanion(finishedAt: Value(finishedAt), modifiedAt: Value(DateTime.now())),
        )
        .then((updated) => updated.first);
  }

  Future<Fic> deleteFic(String id) async {
    return (update(fics)..where((fics) => fics.id.equals(id)))
        .writeReturning(
          FicsCompanion(isDeleted: const Value(true), modifiedAt: Value(DateTime.now())),
        )
        .then((updated) => updated.first);
  }

  Future<Fic> permanentlyDeleteFic(String id) {
    return (delete(
      fics,
    )..where((fics) => fics.id.equals(id))).goAndReturn().then((deleted) => deleted.first);
  }

  Future<List<Fic>> permanentlyDeleteAllDeleted() {
    return (delete(fics)..where((fics) => fics.isDeleted.equals(true))).goAndReturn();
  }

  Future<Fic> restoreFic(String id) async {
    return (update(fics)..where((fics) => fics.id.equals(id)))
        .writeReturning(
          FicsCompanion(isDeleted: const Value(false), modifiedAt: Value(DateTime.now())),
        )
        .then((updated) => updated.first);
  }

  Future<List<Fic>> restoreAllDeleted() {
    return (update(fics)..where((fics) => fics.isDeleted.equals(true))).writeReturning(
      FicsCompanion(isDeleted: const Value(false), modifiedAt: Value(DateTime.now())),
    );
  }

  /* Import/Export */
  Future<void> importFics(List<Map<String, dynamic>> json) async {
    await batch((batch) {
      batch.insertAll(
        fics,
        json.map(
          (map) => Fic.fromJson({
            ...map,
            "id": const Uuid().v4(),
            "tags":
                (map["tags"] as List<dynamic>?)?.convert(
                  (tags) => jsonEncode(tags.cast<String>()),
                ) ??
                '[]',
            "added_at": map["added_at"] ?? DateTime.now().toIso8601String(),
            "modified_at": DateTime.now().toIso8601String(),
            "is_deleted": switch (map['is_deleted']) {
              0 => false,
              1 => true,
              _ => false,
            },
          }),
        ),
        mode: .insertOrReplace,
      );
    });
  }

  Future<List<Map<String, dynamic>>> exportFics() async {
    return select(fics).map((row) => row.toJson()..remove("id")).get();
  }

  Future<void> deleteAllFics() async {
    await delete(fics).go();
  }
}
