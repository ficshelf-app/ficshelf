import 'dart:async';

import 'package:drift/drift.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/database/shelves_table.dart';
import 'package:injectable/injectable.dart';
import 'package:uuid/uuid.dart';

part 'shelves_dao.g.dart';

typedef ShelfWithStats = ({Shelf shelf, int ficCount, int totalWords, int readingCount});

typedef ShelfBrowseData = ({ShelfWithStats stats, List<Fic> previewFics});

@singleton
@DriftAccessor(tables: [Shelves, FicShelves])
class ShelvesDao extends DatabaseAccessor<Database> with _$ShelvesDaoMixin {
  new(super.attachedDatabase);

  Selectable<Shelf> getAllShelves() {
    return select(shelves)..where((t) => t.isDeleted.equals(false));
  }

  Selectable<Shelf> getShelfById(String id) {
    return (select(shelves)
      ..where((t) => t.id.equals(id))
      ..where((t) => t.isDeleted.equals(false)));
  }

  Future<Shelf> createShelf(Insertable<Shelf> shelf) {
    return into(shelves).insertReturning(shelf);
  }

  Future<Shelf?> updateShelf(ShelfCompanion shelf) {
    return (update(shelves)..where((t) => t.id.equals(shelf.id.value)))
        .writeReturning(shelf.copyWith(modifiedAt: Value(DateTime.now().toUtc())))
        .then((updated) => updated.firstOrNull);
  }

  Future<Shelf?> deleteShelf(String id) {
    return transaction(() async {
      final shelf = await (select(shelves)..where((t) => t.id.equals(id))).getSingleOrNull();

      if (shelf == null) {
        return null;
      }

      final deletedAt = DateTime.now().toUtc();

      await (update(shelves)..where((t) => t.id.equals(id))).write(
        ShelfCompanion(isDeleted: const Value(true), modifiedAt: Value(deletedAt)),
      );
      await (update(ficShelves)..where((t) => t.shelfId.equals(id))).write(
        FicShelfCompanion(isDeleted: const Value(true), modifiedAt: Value(deletedAt)),
      );

      return shelf.copyWith(isDeleted: true, modifiedAt: deletedAt);
    });
  }

  Future<void> assignFicToShelf(String ficId, String shelfId) {
    return into(ficShelves).insertOnConflictUpdate(
      FicShelfCompanion(
        ficId: Value(ficId),
        shelfId: Value(shelfId),
        modifiedAt: Value(DateTime.now().toUtc()),
        isDeleted: const Value(false),
      ),
    );
  }

  Future<void> removeFicFromShelf(String ficId, String shelfId) {
    return (update(ficShelves)
          ..where((t) => t.ficId.equals(ficId))
          ..where((t) => t.shelfId.equals(shelfId)))
        .write(
          FicShelfCompanion(
            isDeleted: const Value(true),
            modifiedAt: Value(DateTime.now().toUtc()),
          ),
        );
  }

  Future<void> setFicShelves(String ficId, List<String> shelfIds) {
    return transaction(() async {
      final currentShelves = await queryShelvesForFic(ficId).get();
      final currentIds = currentShelves.map((s) => s.id).toSet();
      final targetIds = shelfIds.toSet();

      final toAdd = targetIds.difference(currentIds);
      final toRemove = currentIds.difference(targetIds);

      for (final shelfId in toAdd) {
        await assignFicToShelf(ficId, shelfId);
      }
      for (final shelfId in toRemove) {
        await removeFicFromShelf(ficId, shelfId);
      }
    });
  }

  Selectable<Shelf> queryShelvesForFic(String ficId) {
    final query =
        select(shelves).join([innerJoin(ficShelves, ficShelves.shelfId.equalsExp(shelves.id))])
          ..where(ficShelves.ficId.equals(ficId))
          ..where(ficShelves.isDeleted.equals(false))
          ..where(shelves.isDeleted.equals(false));

    return query.map((row) => row.readTable(shelves));
  }

  Selectable<ShelfWithStats> queryShelfStats() {
    final ficCount = db.fics.id.count();
    final totalWords = db.fics.words.sum();
    final readingCount = db.fics.id.count(filter: db.fics.readStatus.equalsValue(.reading));

    final query =
        select(shelves).join([
            leftOuterJoin(
              ficShelves,
              ficShelves.shelfId.equalsExp(shelves.id) & ficShelves.isDeleted.equals(false),
            ),
            leftOuterJoin(
              db.fics,
              db.fics.id.equalsExp(ficShelves.ficId) & db.fics.isDeleted.equals(false),
            ),
          ])
          ..addColumns([ficCount, totalWords, readingCount])
          ..where(shelves.isDeleted.equals(false))
          ..groupBy([shelves.id])
          ..orderBy([OrderingTerm.asc(shelves.name.collate(.noCase))]);

    return query.map(
      (row) => (
        shelf: row.readTable(shelves),
        ficCount: row.read(ficCount) ?? 0,
        totalWords: row.read(totalWords) ?? 0,
        readingCount: row.read(readingCount) ?? 0,
      ),
    );
  }

  Selectable<Fic> queryShelfPreviewFics(String shelfId, {int limit = 3}) {
    final query =
        select(db.fics).join([innerJoin(ficShelves, ficShelves.ficId.equalsExp(db.fics.id))])
          ..where(ficShelves.shelfId.equals(shelfId))
          ..where(ficShelves.isDeleted.equals(false))
          ..where(db.fics.isDeleted.equals(false))
          ..orderBy([
            OrderingTerm(expression: ficShelves.modifiedAt, mode: .desc),
            OrderingTerm(expression: db.fics.addedAt, mode: .desc),
          ])
          ..limit(limit);

    return query.map((row) => row.readTable(db.fics));
  }

  Stream<List<ShelfBrowseData>> queryShelfBrowseData({int previewLimit = 3}) {
    return queryShelfStats().watch().asyncMap((stats) {
      return Future.wait(
        stats.map((stat) async {
          final previewFics = await queryShelfPreviewFics(stat.shelf.id, limit: previewLimit).get();
          return (stats: stat, previewFics: previewFics);
        }),
      );
    });
  }

  Future<void> importShelves(List<Map<String, dynamic>> json) async {
    if (json.isEmpty) {
      return;
    }

    await batch((batch) {
      batch.insertAll(
        shelves,
        json.map(
          (map) => Shelf.fromJson({
            ...map,
            'id': switch (map['id']) {
              final String id when Uuid.isValidUUID(fromString: id) => id,
              _ => const Uuid().v4(),
            },
            'created_at': map['created_at'] ?? DateTime.now().toUtc().toIso8601String(),
            'modified_at': map['modified_at'] ?? DateTime.now().toUtc().toIso8601String(),
            'is_deleted': map['is_deleted'] ?? false,
          }),
        ),
        mode: .insertOrReplace,
      );
    });
  }

  Future<void> importFicShelves(
    List<Map<String, dynamic>> json, {
    Map<String, String> ficIdRemap = const {},
  }) async {
    if (json.isEmpty) {
      return;
    }

    final assignments = json
        .where(
          (map) => _readAssignmentId(map, 'fic') != null && _readAssignmentId(map, 'shelf') != null,
        )
        .map(
          (map) => FicShelf.fromJson({
            ...map,
            'fic_id': ficIdRemap[_readAssignmentId(map, 'fic')] ?? _readAssignmentId(map, 'fic'),
            'shelf_id': _readAssignmentId(map, 'shelf'),
            'modified_at': map['modified_at'] ?? DateTime.now().toUtc().toIso8601String(),
            'is_deleted': map['is_deleted'] ?? false,
          }),
        )
        .toList(growable: false);

    if (assignments.isEmpty) {
      return;
    }

    await batch((batch) {
      batch.insertAll(ficShelves, assignments, mode: .insertOrReplace);
    });
  }

  Future<List<Map<String, dynamic>>> exportShelves() {
    return select(shelves).map((row) => row.toJson()).get();
  }

  Future<List<Map<String, dynamic>>> exportFicShelves() {
    return select(ficShelves)
        .map(
          (row) => {
            'fic_id': row.ficId,
            'shelf_id': row.shelfId,
            'modified_at': row.modifiedAt.toIso8601String(),
            'is_deleted': row.isDeleted,
          },
        )
        .get();
  }

  Future<List<Shelf>> getAllShelvesForSync() {
    return select(shelves).get();
  }

  Future<List<FicShelf>> getAllFicShelvesForSync() {
    return select(ficShelves).get();
  }

  String? _readAssignmentId(Map<String, dynamic> map, String prefix) {
    final snakeCase = map['${prefix}_id'];
    if (snakeCase is String && snakeCase.isNotEmpty) {
      return snakeCase;
    }

    final camelCase = map['${prefix}Id'];
    if (camelCase is String && camelCase.isNotEmpty) {
      return camelCase;
    }

    return null;
  }
}
