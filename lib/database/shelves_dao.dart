import 'package:drift/drift.dart';
import 'package:ficshelf/database/database.dart';
import 'package:ficshelf/database/shelves_table.dart';
import 'package:injectable/injectable.dart';

part 'shelves_dao.g.dart';

/// Data class for a shelf with its associated fic count
class ShelfWithCount {
  final Shelf shelf;
  final int ficCount;

  ShelfWithCount({required this.shelf, required this.ficCount});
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

  Future<Shelf?> deleteShelf(String id) {
    return (delete(
      shelves,
    )..where((t) => t.id.equals(id))).goAndReturn().then((updated) => updated.firstOrNull);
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

    final query = select(shelves).join([
      leftOuterJoin(ficShelves, ficShelves.shelfId.equalsExp(shelves.id)),
    ]);

    query.addColumns([countColumn]);
    query.groupBy([shelves.id]);

    return query.map((row) {
      final count = row.read(countColumn) ?? 0;
      return ShelfWithCount(
        shelf: row.readTable(shelves),
        ficCount: count,
      );
    });
  }
}
