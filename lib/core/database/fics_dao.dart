import 'dart:convert';

import 'package:drift/drift.dart';
// ignore: experimental_member_use
import 'package:drift/extensions/json1.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/database/fics_table.dart';
import 'package:ficshelf/core/database/shelves_table.dart';
import 'package:ficshelf/core/network/dto/read_status.dart';
import 'package:ficshelf/features/milestones/milestone.dart';
import 'package:ficshelf/features/fics/library/data/search_criteria.dart';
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

    if (criteria.ficStatus != null) {
      dbQuery.where(fics.status.equalsValue(.fromValue(criteria.ficStatus)));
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

  Selectable<Fic> queryFic(String id) {
    return (select(fics)
      ..where((fics) => fics.id.equals(id))
      ..limit(1));
  }

  Selectable<Fic> queryCurrentlyReading(int limit) {
    return (select(fics)
      ..where((fics) => fics.isDeleted.equals(false))
      ..where((fics) => fics.readStatus.equals(ReadStatus.reading.value))
      ..limit(limit));
  }

  Selectable<Fic> queryRecentlyFinished(int limit) {
    return (select(fics)
      ..where((fics) => fics.isDeleted.equals(false))
      ..where((fics) => fics.readStatus.equals(ReadStatus.finished.value))
      ..orderBy([(fics) => OrderingTerm.desc(fics.finishedAt)])
      ..limit(limit));
  }

  Selectable<Fic> queryLatestUnread(int limit) {
    return (select(fics)
      ..where((fics) => fics.isDeleted.equals(false))
      ..where((fics) => fics.readStatus.equals(ReadStatus.unread.value))
      ..orderBy([(fics) => OrderingTerm.desc(fics.addedAt)])
      ..limit(limit));
  }

  Selectable<Fic> queryDeleted() {
    return (select(fics)..where((fics) => fics.isDeleted.equals(true)));
  }

  Selectable<int> _queryAggregateCount({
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

  Selectable<int> queryUniqueAuthorCount({DateTime? startDate, DateTime? endDate}) {
    return _queryAggregateCount(
      aggregate: fics.author.count(distinct: true),
      startDate: startDate,
      endDate: endDate,
    );
  }

  Selectable<int> queryReadCount({DateTime? startDate, DateTime? endDate}) {
    return _queryAggregateCount(aggregate: fics.id.count(), startDate: startDate, endDate: endDate);
  }

  Selectable<int> queryWordsRead({DateTime? startDate, DateTime? endDate}) {
    return _queryAggregateCount(
      aggregate: fics.words.sum(),
      startDate: startDate,
      endDate: endDate,
    );
  }

  Selectable<int> queryFicCount() {
    final ficCount = fics.id.count();

    final query = selectOnly(fics)..addColumns([ficCount]);

    return query.map((row) => row.read(ficCount) ?? 0);
  }

  Selectable<Fic?> queryFicForSource(String source) {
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
    return transaction(() async {
      await (delete(ficShelves)..where((t) => t.ficId.equals(id))).go();

      return (delete(
        fics,
      )..where((fics) => fics.id.equals(id))).goAndReturn().then((deleted) => deleted.firstOrNull);
    });
  }

  Future<List<Fic>> permanentlyDeleteAllDeleted() {
    return transaction(() async {
      final deletedIds =
          await (selectOnly(fics)
                ..addColumns([fics.id])
                ..where(fics.isDeleted.equals(true)))
              .map((row) => row.read(fics.id))
              .get();

      if (deletedIds.isNotEmpty) {
        await (delete(ficShelves)..where((t) => t.ficId.isIn(deletedIds.nonNulls))).go();
      }

      return (delete(fics)..where((fics) => fics.isDeleted.equals(true))).goAndReturn();
    });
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

  // Import/export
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
            "tags": map["tags"] is List<dynamic>
                ? jsonEncode((map["tags"] as List<dynamic>).cast<String>())
                : '[]',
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
    await transaction(() async {
      await delete(ficShelves).go();
      await delete(fics).go();
    });
  }

  Future<List<Fic>> getAllFicsForSync() {
    return select(fics).get();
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
  Selectable<MilestoneStats> queryMilestoneStats() {
    // Drift stores SQLite DateTime columns as Unix timestamps, so date
    // functions must opt into unixepoch and localtime to reflect user dates.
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
        COALESCE(SUM(CASE WHEN rating = 10        THEN 1 ELSE 0 END), 0)      AS top_rated_count,
        COALESCE(SUM(CASE WHEN review IS NOT NULL AND review != '' THEN 1 ELSE 0 END), 0) AS reviewed_count,
        COALESCE(SUM(CASE WHEN read_status = 'finished' AND source LIKE '%archiveofourown.org%' THEN 1 ELSE 0 END), 0) AS finished_ao3,
        COALESCE(SUM(CASE WHEN read_status = 'finished' AND source LIKE '%fanfiction.net%'      THEN 1 ELSE 0 END), 0) AS finished_ffn,
        COALESCE(SUM(CASE WHEN status = 'ongoing' AND read_status = 'reading' THEN 1 ELSE 0 END), 0) AS ongoing_reading_count,
        (SELECT COALESCE(MAX(daily_count), 0)
         FROM (SELECT COUNT(*) AS daily_count
               FROM fics f2
               WHERE f2.read_status = 'finished' AND f2.is_deleted = 0 AND f2.finished_at IS NOT NULL
               GROUP BY DATE(f2.finished_at, 'unixepoch', 'localtime'))) AS max_fics_per_day,
        COALESCE(SUM(CASE WHEN read_status = 'finished' AND words < 5000 THEN 1 ELSE 0 END), 0) AS finished_short_fics,
        COALESCE(SUM(CASE WHEN read_status = 'finished' AND finished_at IS NOT NULL
            AND DATE(finished_at, 'unixepoch', 'localtime') = DATE(added_at, 'unixepoch', 'localtime') THEN 1 ELSE 0 END), 0) AS finished_same_day,
        (SELECT COALESCE(MAX(author_count), 0)
         FROM (SELECT COUNT(*) AS author_count
               FROM fics f3
               WHERE f3.read_status = 'finished' AND f3.is_deleted = 0
               GROUP BY f3.author)) AS max_fics_same_author,
        (SELECT COUNT(*) FROM shelves) AS shelf_count,
        COALESCE(SUM(CASE WHEN read_status = 'finished' AND finished_at IS NOT NULL
            AND CAST(strftime('%H', finished_at, 'unixepoch', 'localtime') AS INTEGER) BETWEEN 0 AND 3 THEN 1 ELSE 0 END), 0) AS finished_past_midnight,
        COALESCE(SUM(CASE WHEN read_status = 'finished' AND finished_at IS NOT NULL
            AND CAST(strftime('%H', finished_at, 'unixepoch', 'localtime') AS INTEGER) BETWEEN 5 AND 7 THEN 1 ELSE 0 END), 0) AS finished_early_morning,
        COALESCE(SUM(CASE WHEN read_status = 'finished' AND finished_at IS NOT NULL
            AND strftime('%w', finished_at, 'unixepoch', 'localtime') IN ('0', '6') THEN 1 ELSE 0 END), 0) AS finished_on_weekend,
        COALESCE(SUM(CASE WHEN read_status = 'finished' AND finished_at IS NOT NULL
            AND strftime('%m-%d', finished_at, 'unixepoch', 'localtime') = '01-01' THEN 1 ELSE 0 END), 0) AS finished_on_new_year,
        COALESCE(SUM(CASE WHEN read_status = 'finished' AND finished_at IS NOT NULL
            AND strftime('%m-%d', finished_at, 'unixepoch', 'localtime') = '02-14' THEN 1 ELSE 0 END), 0) AS finished_on_valentines,
        COALESCE(SUM(CASE WHEN read_status = 'finished' AND finished_at IS NOT NULL
            AND strftime('%m-%d', finished_at, 'unixepoch', 'localtime') = '10-31' THEN 1 ELSE 0 END), 0) AS finished_on_halloween,
        COALESCE(SUM(CASE WHEN read_status = 'finished' AND finished_at IS NOT NULL
            AND strftime('%m-%d', finished_at, 'unixepoch', 'localtime') = '12-25' THEN 1 ELSE 0 END), 0) AS finished_on_christmas,
        COALESCE(SUM(CASE WHEN read_status = 'finished' AND finished_at IS NOT NULL
            AND strftime('%m-%d', finished_at, 'unixepoch', 'localtime') = '12-31' THEN 1 ELSE 0 END), 0) AS finished_on_nye,
        COALESCE(SUM(CASE WHEN read_status = 'finished' AND finished_at IS NOT NULL
            AND strftime('%m-%d', finished_at, 'unixepoch', 'localtime') = '03-17' THEN 1 ELSE 0 END), 0) AS finished_on_st_patricks,
        COALESCE(SUM(CASE WHEN read_status = 'finished' AND finished_at IS NOT NULL
            AND strftime('%m-%d', finished_at, 'unixepoch', 'localtime') = '04-01' THEN 1 ELSE 0 END), 0) AS finished_on_april_fools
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
        finishedShortFics: row.read<int>('finished_short_fics'),
        finishedSameDay: row.read<int>('finished_same_day'),
        maxFicsSameAuthor: row.read<int>('max_fics_same_author'),
        shelfCount: row.read<int>('shelf_count'),
        finishedPastMidnight: row.read<int>('finished_past_midnight'),
        finishedEarlyMorning: row.read<int>('finished_early_morning'),
        finishedOnWeekend: row.read<int>('finished_on_weekend'),
        finishedOnNewYear: row.read<int>('finished_on_new_year'),
        finishedOnValentines: row.read<int>('finished_on_valentines'),
        finishedOnHalloween: row.read<int>('finished_on_halloween'),
        finishedOnChristmas: row.read<int>('finished_on_christmas'),
        finishedOnNye: row.read<int>('finished_on_nye'),
        finishedOnStPatricks: row.read<int>('finished_on_st_patricks'),
        finishedOnAprilFools: row.read<int>('finished_on_april_fools'),
      ),
    );
  }

  Future<void> triggerRefresh() async {
    db.notifyUpdates({.onTable(fics, kind: .update)});
  }
}
