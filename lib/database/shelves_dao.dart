import 'dart:async';

import 'package:drift/drift.dart';
import 'package:ficshelf/database/database.dart';
import 'package:ficshelf/database/shelves_table.dart';
import 'package:uuid/uuid.dart';
import 'package:injectable/injectable.dart';

part 'shelves_dao.g.dart';

/// Data class for a shelf with its associated fic count
class ShelfWithCount {
  final Shelf shelf;
  final int ficCount;

  ShelfWithCount({required this.shelf, required this.ficCount});
}

class ShelfBrowseStats {
  final Shelf shelf;
  final int ficCount;
  final int totalWords;
  final int unreadCount;
  final int readingCount;
  final int finishedCount;
  final int abandonedCount;

  const ShelfBrowseStats({
    required this.shelf,
    required this.ficCount,
    required this.totalWords,
    required this.unreadCount,
    required this.readingCount,
    required this.finishedCount,
    required this.abandonedCount,
  });
}

class ShelfBrowseData {
  final ShelfBrowseStats stats;
  final List<Fic> previewFics;

  const ShelfBrowseData({required this.stats, required this.previewFics});
}

@singleton
@DriftAccessor(tables: [Shelves, FicShelves])
class ShelvesDao extends DatabaseAccessor<Database> with _$ShelvesDaoMixin {
  ShelvesDao(super.attachedDatabase);

  Selectable<Shelf> getAllShelves() {
    return select(shelves);
  }

  Selectable<Shelf> getShelfById(String id) {
    return (select(shelves)..where((t) => t.id.equals(id)));
  }

  Future<Shelf> createShelf(Insertable<Shelf> shelf) {
    return into(shelves).insertReturning(shelf);
  }

  Future<Shelf?> updateShelf(ShelfCompanion shelf) {
    return (update(shelves)..where((t) => t.id.equals(shelf.id.value)))
        .writeReturning(shelf.copyWith(modifiedAt: Value(DateTime.now().toUtc())))
        .then((updated) => updated.firstOrNull);
  }

  Future<Shelf?> deleteShelf(String id) async {
    return transaction(() async {
      final shelf = await getShelfById(id).getSingleOrNull();

      if (shelf == null) {
        return null;
      }

      await (delete(ficShelves)..where((t) => t.shelfId.equals(id))).go();
      await (delete(shelves)..where((t) => t.id.equals(id))).go();

      return shelf;
    });
  }

  Future<void> assignFicToShelf(String ficId, String shelfId) {
    return into(ficShelves).insertOnConflictUpdate(
      FicShelfCompanion(
        ficId: Value(ficId),
        shelfId: Value(shelfId),
        modifiedAt: Value(DateTime.now().toUtc()),
      ),
    );
  }

  Future<void> removeFicFromShelf(String ficId, String shelfId) {
    return (delete(ficShelves)
          ..where((t) => t.ficId.equals(ficId))
          ..where((t) => t.shelfId.equals(shelfId)))
        .go();
  }

  Future<void> setFicShelves(String ficId, List<String> shelfIds) async {
    final currentShelves = await getShelvesForFic(ficId).get();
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
  }

  Selectable<Shelf> getShelvesForFic(String ficId) {
    final query = select(shelves).join([
      innerJoin(ficShelves, ficShelves.shelfId.equalsExp(shelves.id)),
    ])..where(ficShelves.ficId.equals(ficId));

    return query.map((row) => row.readTable(shelves));
  }

  Selectable<ShelfWithCount> getAllShelvesWithFicCount() {
    final countColumn = ficShelves.ficId.count();

    final query = select(
      shelves,
    ).join([leftOuterJoin(ficShelves, ficShelves.shelfId.equalsExp(shelves.id))]);

    query.addColumns([countColumn]);
    query.groupBy([shelves.id]);

    return query.map((row) {
      final count = row.read(countColumn) ?? 0;
      return ShelfWithCount(shelf: row.readTable(shelves), ficCount: count);
    });
  }

  Future<List<ShelfBrowseStats>> getShelfBrowseStats() {
    return customSelect(
      '''
      SELECT
        s.id,
        s.name,
        s.color,
        s.description,
        s.icon,
        s.created_at,
        s.updated_at,
        s.modified_at,
        COUNT(f.id) AS fic_count,
        COALESCE(SUM(f.words), 0) AS total_words,
        COALESCE(SUM(CASE WHEN f.read_status = 'unread' THEN 1 ELSE 0 END), 0) AS unread_count,
        COALESCE(SUM(CASE WHEN f.read_status = 'reading' THEN 1 ELSE 0 END), 0) AS reading_count,
        COALESCE(SUM(CASE WHEN f.read_status = 'finished' THEN 1 ELSE 0 END), 0) AS finished_count,
        COALESCE(SUM(CASE WHEN f.read_status = 'abandoned' THEN 1 ELSE 0 END), 0) AS abandoned_count
      FROM shelves s
      LEFT JOIN fic_shelves fs ON fs.shelf_id = s.id
      LEFT JOIN fics f ON f.id = fs.fic_id AND f.is_deleted = 0
      GROUP BY s.id
      ORDER BY s.name COLLATE NOCASE
      ''',
      readsFrom: {shelves, ficShelves, db.fics},
    ).map((row) {
      final shelf = Shelf(
        id: row.read<String>('id'),
        name: row.read<String>('name'),
        color: row.readNullable<String>('color'),
        description: row.readNullable<String>('description'),
        icon: row.readNullable<String>('icon'),
        createdAt: row.read<DateTime>('created_at'),
        updatedAt: row.readNullable<DateTime>('updated_at'),
        modifiedAt: row.read<DateTime>('modified_at'),
      );

      return ShelfBrowseStats(
        shelf: shelf,
        ficCount: row.read<int>('fic_count'),
        totalWords: row.read<int>('total_words'),
        unreadCount: row.read<int>('unread_count'),
        readingCount: row.read<int>('reading_count'),
        finishedCount: row.read<int>('finished_count'),
        abandonedCount: row.read<int>('abandoned_count'),
      );
    }).get();
  }

  Future<List<Fic>> getShelfPreviewFics(String shelfId, {int limit = 3}) {
    final query =
        select(db.fics).join([innerJoin(ficShelves, ficShelves.ficId.equalsExp(db.fics.id))])
          ..where(ficShelves.shelfId.equals(shelfId))
          ..where(db.fics.isDeleted.equals(false))
          ..orderBy([
            OrderingTerm(expression: ficShelves.modifiedAt, mode: .desc),
            OrderingTerm(expression: db.fics.addedAt, mode: .desc),
          ])
          ..limit(limit);

    return query.map((row) => row.readTable(db.fics)).get();
  }

  Stream<List<ShelfBrowseData>> watchShelfBrowseData({int previewLimit = 3}) {
    return Stream.multi((controller) {
      Future<void> pending = Future.value();

      Future<void> emit() {
        pending = pending.then((_) async {
          final stats = await getShelfBrowseStats();
          final data = <ShelfBrowseData>[];

          for (final stat in stats) {
            final previewFics = await getShelfPreviewFics(stat.shelf.id, limit: previewLimit);
            data.add(ShelfBrowseData(stats: stat, previewFics: previewFics));
          }

          controller.add(data);
        });

        return pending;
      }

      final subscriptions = <StreamSubscription<void>>[
        db.tableUpdates(TableUpdateQuery.onTable(shelves)).listen((_) => emit()),
        db.tableUpdates(TableUpdateQuery.onTable(ficShelves)).listen((_) => emit()),
        db.tableUpdates(TableUpdateQuery.onTable(db.fics)).listen((_) => emit()),
      ];

      emit();

      controller.onCancel = () async {
        for (final subscription in subscriptions) {
          await subscription.cancel();
        }
      };
    }, isBroadcast: true);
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
            'id': map['id'] is String && Uuid.isValidUUID(fromString: map['id'])
                ? map['id']
                : const Uuid().v4(),
            'created_at': map['created_at'] ?? DateTime.now().toUtc().toIso8601String(),
            'modified_at': map['modified_at'] ?? DateTime.now().toUtc().toIso8601String(),
          }),
        ),
        mode: .insertOrReplace,
      );
    });
  }

  Future<void> importFicShelves(List<Map<String, dynamic>> json) async {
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
            'ficId': _readAssignmentId(map, 'fic'),
            'shelfId': _readAssignmentId(map, 'shelf'),
            'modified_at': map['modified_at'] ?? DateTime.now().toUtc().toIso8601String(),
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
          },
        )
        .get();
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
