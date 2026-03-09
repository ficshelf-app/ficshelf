import 'dart:convert';

import 'package:drift/drift.dart';
// ignore: experimental_member_use
import 'package:drift/extensions/json1.dart';
import 'package:ficshelf/database/database.dart';
import 'package:ficshelf/database/fics_table.dart';
import 'package:ficshelf/database/shelves_table.dart';
import 'package:ficshelf/models/read_status.dart';
import 'package:ficshelf/models/milestone.dart';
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

  Future<Fic?> getRandomUnread() {
    return (select(fics)
          ..where((f) => f.isDeleted.equals(false))
          ..where((f) => f.readStatus.equals(ReadStatus.unread.value))
          ..orderBy([(f) => OrderingTerm(expression: const FunctionCallExpression('RANDOM', []))])
          ..limit(1))
        .getSingleOrNull();
  }

  /// Returns a single-row stream with every stat needed to evaluate all milestones.
  /// Uses one SQL round-trip rather than N separate watches.
  Selectable<MilestoneStats> watchMilestoneStats() {
    return customSelect(
      '''
      SELECT
        COUNT(*) AS total_fic_count,
        COALESCE(SUM(CASE WHEN read_status = 'finished' THEN 1 ELSE 0 END), 0)  AS finished_count,
        COALESCE(SUM(CASE WHEN read_status = 'unread'   THEN 1 ELSE 0 END), 0)  AS unread_count,
        COALESCE(SUM(CASE WHEN read_status = 'abandoned' THEN 1 ELSE 0 END), 0) AS abandoned_count,
        COALESCE(SUM(CASE WHEN read_status = 'finished' THEN words ELSE 0 END), 0) AS total_words_read,
        COALESCE(COUNT(DISTINCT CASE WHEN read_status = 'finished' THEN author END), 0) AS unique_authors_read,
        COALESCE(SUM(CASE WHEN read_status = 'finished' AND words >= 100000  THEN 1 ELSE 0 END), 0) AS finished_over_100k_words,
        COALESCE(SUM(CASE WHEN read_status = 'finished' AND words >= 500000  THEN 1 ELSE 0 END), 0) AS finished_over_500k_words,
        COALESCE(SUM(CASE WHEN read_status = 'finished' AND words >= 1000000 THEN 1 ELSE 0 END), 0) AS finished_over_1m_words,
        COALESCE(SUM(CASE WHEN read_status = 'finished' AND chapters >= 50  THEN 1 ELSE 0 END), 0) AS finished_over_50_chapters,
        COALESCE(SUM(CASE WHEN read_status = 'finished' AND chapters >= 100 THEN 1 ELSE 0 END), 0) AS finished_over_100_chapters,
        COALESCE(SUM(CASE WHEN read_status = 'finished' AND chapters >= 200 THEN 1 ELSE 0 END), 0) AS finished_over_200_chapters,
        COALESCE(SUM(CASE WHEN rating IS NOT NULL THEN 1 ELSE 0 END), 0)      AS rated_count,
        COALESCE(SUM(CASE WHEN rating = 5         THEN 1 ELSE 0 END), 0)      AS top_rated_count,
        COALESCE(SUM(CASE WHEN review IS NOT NULL AND review != '' THEN 1 ELSE 0 END), 0) AS reviewed_count,
        COALESCE(SUM(CASE WHEN read_status = 'finished' AND source LIKE '%archiveofourown.org%' THEN 1 ELSE 0 END), 0) AS finished_ao3,
        COALESCE(SUM(CASE WHEN read_status = 'finished' AND source LIKE '%fanfiction.net%'      THEN 1 ELSE 0 END), 0) AS finished_ffn,
        COALESCE(SUM(CASE WHEN status = 'ongoing' AND read_status = 'reading' THEN 1 ELSE 0 END), 0) AS ongoing_reading_count,
        (SELECT COALESCE(MAX(daily_count), 0)
         FROM (SELECT COUNT(*) AS daily_count
               FROM fics f2
               WHERE f2.read_status = 'finished' AND f2.is_deleted = 0 AND f2.finished_at IS NOT NULL
               GROUP BY DATE(f2.finished_at))) AS max_fics_per_day
      FROM fics
      WHERE is_deleted = 0
      ''',
      readsFrom: {fics},
    ).map(
      (row) => MilestoneStats(
        totalFicCount: row.read<int>('total_fic_count'),
        finishedCount: row.read<int>('finished_count'),
        unreadCount: row.read<int>('unread_count'),
        abandonedCount: row.read<int>('abandoned_count'),
        totalWordsRead: row.read<int>('total_words_read'),
        uniqueAuthorsRead: row.read<int>('unique_authors_read'),
        finishedOver100kWords: row.read<int>('finished_over_100k_words'),
        finishedOver500kWords: row.read<int>('finished_over_500k_words'),
        finishedOver1mWords: row.read<int>('finished_over_1m_words'),
        finishedOver50Chapters: row.read<int>('finished_over_50_chapters'),
        finishedOver100Chapters: row.read<int>('finished_over_100_chapters'),
        finishedOver200Chapters: row.read<int>('finished_over_200_chapters'),
        ratedCount: row.read<int>('rated_count'),
        topRatedCount: row.read<int>('top_rated_count'),
        reviewedCount: row.read<int>('reviewed_count'),
        finishedAo3Count: row.read<int>('finished_ao3'),
        finishedFfnCount: row.read<int>('finished_ffn'),
        ongoingReadingCount: row.read<int>('ongoing_reading_count'),
        maxFicsPerDay: row.read<int>('max_fics_per_day'),
      ),
    );
  }

  Future<void> triggerRefresh() async {
    db.notifyUpdates({.onTable(fics, kind: .update)});
  }
}
