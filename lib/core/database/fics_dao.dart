import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:drift/extensions/json1.dart';
import 'package:ficfetch/ficfetch.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/database/fics_table.dart';
import 'package:ficshelf/core/database/purged_fics_table.dart';
import 'package:ficshelf/core/database/shelves_table.dart';
import 'package:ficshelf/core/model/read_status.dart';
import 'package:ficshelf/core/model/search_criteria.dart';
import 'package:injectable/injectable.dart';
import 'package:uuid/uuid.dart';

part 'fics_dao.g.dart';

@singleton
@DriftAccessor(tables: [Fics, FicShelves, PurgedFics])
class FicsDao extends DatabaseAccessor<Database> with _$FicsDaoMixin {
  new(super.attachedDatabase);

  Future<Fic> createFic(Insertable<Fic> fic) {
    return into(fics).insertReturning(fic);
  }

  Future<Fic> saveFic(FicsCompanion fic, List<String> shelfIds) {
    return transaction(() async {
      final saved = fic.id.present
          ? await updateFic(fic) ?? (throw StateError('Fic ${fic.id.value} not found'))
          : await createFic(fic);
      await attachedDatabase.shelvesDao.setFicShelves(saved.id, shelfIds);
      return saved;
    });
  }

  Selectable<Fic> searchFics({
    required SearchCriteria criteria,
    required String sortField,
    required String sortDirection,
    required int pageKey,
    required int pageSize,
  }) {
    final dbQuery = select(fics).join([])..where(fics.isDeleted.equals(false));

    if (criteria.shelfId != null) {
      dbQuery.join([
        innerJoin(
          ficShelves,
          ficShelves.ficId.equalsExp(fics.id) &
              ficShelves.shelfId.equals(criteria.shelfId!) &
              ficShelves.isDeleted.equals(false),
        ),
      ]);
    }
    dbQuery
      ..limit(pageSize, offset: (pageKey - 1) * pageSize)
      ..orderBy([
        OrderingTerm(
          expression: fics.columnsByName[sortField] ?? fics.addedAt,
          mode: sortDirection == 'asc' ? OrderingMode.asc : OrderingMode.desc,
        ),
        OrderingTerm.asc(fics.id),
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
          existsQuery(
            select(fics.pairings.jsonEach(this))
              ..where((pairings) => pairings.value.cast<String>().contains(criteria.query!)),
          ),
        ]),
      );
    }

    if (criteria.readStatus != null && criteria.readStatus != ReadStatus.all) {
      dbQuery.where(fics.readStatus.equals(criteria.readStatus!.value));
    }

    if (criteria.ficStatus != null) {
      dbQuery.where(fics.status.equalsValue(criteria.ficStatus));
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

  Future<Fic?> findFicForUrl(String url) async {
    final key = _storyKey(url);
    final storyId = RegExp(r'(\d+)$').firstMatch(key)?.group(1);
    final candidates =
        await (select(fics)..where(
              (fics) => storyId == null ? fics.source.equals(key) : fics.source.like('%$storyId%'),
            ))
            .get();
    final matches = candidates.where((fic) => _storyKey(fic.source!) == key).toList()
      ..sort((a, b) => a.isDeleted == b.isDeleted ? 0 : (a.isDeleted ? 1 : -1));
    return matches.firstOrNull;
  }

  static String _storyKey(String url) {
    try {
      final (:canonicalUrl, :site) = normalizeUrl(url);
      return site == Site.ffn
          ? canonicalUrl.substring(0, canonicalUrl.indexOf('/1/'))
          : canonicalUrl;
    } on UnsupportedUrlError {
      return url.trim();
    } on FormatException {
      return url.trim();
    }
  }

  Future<Fic?> _patch(String id, FicsCompanion changes) {
    return (update(fics)..where((fics) => fics.id.equals(id)))
        .writeReturning(changes.copyWith(modifiedAt: Value(DateTime.now().toUtc())))
        .then((updated) => updated.firstOrNull);
  }

  Future<Fic?> updateFic(FicsCompanion fic) => _patch(fic.id.value, fic);

  Future<void> updateFics(Iterable<FicsCompanion> changes) => transaction(() async {
    for (final change in changes) {
      await updateFic(change);
    }
  });

  Future<Fic?> updateRating(String id, int? rating) =>
      _patch(id, FicsCompanion(rating: Value(rating)));

  Future<Fic?> updateReadStatus(
    String id,
    ReadStatus status, {
    DateTime? finishedAt,
    int? readChapter,
  }) {
    return _patch(
      id,
      FicsCompanion(
        readStatus: Value(status),
        finishedAt: Value(finishedAt?.toUtc()),
        readChapter: Value(readChapter),
      ),
    );
  }

  Future<Fic?> updateReadChapter(String id, int readChapter) =>
      _patch(id, FicsCompanion(readChapter: Value(readChapter)));

  Future<Fic?> updateFinishedAt(String id, DateTime? finishedAt) =>
      _patch(id, FicsCompanion(finishedAt: Value(finishedAt?.toUtc())));

  Future<Fic?> deleteFic(String id) => _patch(id, const FicsCompanion(isDeleted: Value(true)));

  Future<void> _recordPurges(Iterable<String> ids) {
    return batch((batch) {
      batch.insertAll(purgedFics, [
        for (final id in ids) PurgedFicCompanion.insert(ficId: id),
      ], mode: .insertOrIgnore);
    });
  }

  Future<List<Fic>> _purge(Expression<bool> Function(Expression<String> ficId) matching) {
    return transaction(() async {
      await (delete(ficShelves)..where((t) => matching(t.ficId))).go();
      await (delete(db.ficRefreshStates)..where((t) => matching(t.ficId))).go();
      final deleted = await (delete(fics)..where((t) => matching(t.id))).goAndReturn();
      await _recordPurges(deleted.map((fic) => fic.id));
      return deleted;
    });
  }

  Future<Fic?> permanentlyDeleteFic(String id) async {
    final deleted = await _purge((ficId) => ficId.equals(id));
    return deleted.firstOrNull;
  }

  Future<List<Fic>> permanentlyDeleteAllDeleted() {
    return _purge(
      (ficId) => ficId.isInQuery(
        selectOnly(fics)
          ..addColumns([fics.id])
          ..where(fics.isDeleted.equals(true)),
      ),
    );
  }

  Future<Fic?> restoreFic(String id) => _patch(id, const FicsCompanion(isDeleted: Value(false)));

  Future<List<Fic>> restoreAllDeleted() {
    return (update(fics)..where((fics) => fics.isDeleted.equals(true))).writeReturning(
      FicsCompanion(isDeleted: const Value(false), modifiedAt: Value(DateTime.now().toUtc())),
    );
  }

  // Import/export
  Future<Map<String, String>> importFics(List<Map<String, dynamic>> json) async {
    final purgedIds = {for (final purged in await getAllPurgesForSync()) purged.ficId};
    final rekeyed = {
      for (final map in json)
        if (map['id'] case final String id
            when !Uuid.isValidUUID(fromString: id) || purgedIds.contains(id))
          id: const Uuid().v4(),
    };
    await batch((batch) {
      batch.insertAll(
        fics,
        json.map(
          (map) => Fic.fromJson({
            ...map,
            'id': switch (map['id']) {
              final String id => rekeyed[id] ?? id,
              _ => const Uuid().v4(),
            },
            'tags': _encodeStringList(map['tags']),
            'pairings': _encodeStringList(map['pairings']),
            'added_at': map['added_at'] ?? DateTime.now().toUtc().toIso8601String(),
            'modified_at': DateTime.now().toUtc().toIso8601String(),
            'is_deleted': switch (map['is_deleted']) {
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
    return rekeyed;
  }

  static String _encodeStringList(Object? value) =>
      value is List<dynamic> ? jsonEncode(value.cast<String>()) : '[]';

  Future<void> deleteAllFics() async {
    await transaction(() async {
      await _purge((_) => const Constant(true));
      await delete(db.milestoneUnlocks).go();
    });
  }

  Future<List<Fic>> getAllFicsForSync() {
    return select(fics).get();
  }

  Future<List<PurgedFic>> getAllPurgesForSync() => select(purgedFics).get();

  Future<void> applyPurges(List<PurgedFic> remotePurges) async {
    await batch((batch) {
      batch.insertAll(
        purgedFics,
        remotePurges.map((purged) => purged.toCompanion(true)),
        mode: .insertOrReplace,
      );
    });
    final purgedIds = selectOnly(purgedFics)..addColumns([purgedFics.ficId]);
    await _purge((ficId) => ficId.isInQuery(purgedIds));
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
}
