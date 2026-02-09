import 'package:drift/drift.dart';
import 'package:ficshelf/database/database.dart';
import 'package:ficshelf/database/shelves_table.dart';
import 'package:injectable/injectable.dart';

part 'shelves_dao.g.dart';

@singleton
@DriftAccessor(tables: [Shelves, FicShelves])
class ShelvesDao extends DatabaseAccessor<Database> with _$ShelvesDaoMixin {
  ShelvesDao(super.attachedDatabase);

  Selectable<Shelf> getAllShelves() {
    return select(shelves);
  }

  Future<Shelf> createShelf(Insertable<Shelf> shelf) {
    return into(shelves).insertReturning(shelf);
  }

  Future<Shelf?> updateShelf(ShelvesCompanion shelf) {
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
      FicShelvesCompanion(
        ficId: Value(ficId),
        shelfId: Value(shelfId),
        modifiedAt: Value(DateTime.now().toUtc()),
      ),
    );
  }

  Future<void> removeFicFromShelf(String ficId, String shelfId) {
    return (update(ficShelves)
          ..where((t) => t.ficId.equals(ficId))
          ..where((t) => t.shelfId.equals(shelfId)))
        .write(FicShelvesCompanion(modifiedAt: Value(DateTime.now().toUtc())));
  }

  Selectable<Shelf> getShelvesForFic(String ficId) {
    final query = select(shelves).join([
      innerJoin(ficShelves, ficShelves.shelfId.equalsExp(shelves.id)),
    ])..where(ficShelves.ficId.equals(ficId));

    return query.map((row) => row.readTable(shelves));
  }
}
