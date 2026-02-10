import 'package:drift/drift.dart';
import 'package:ficshelf/database/database.dart';
import 'package:ficshelf/database/shelves_dao.dart';
import 'package:injectable/injectable.dart';

@singleton
class ShelfService {
  final ShelvesDao _shelvesDao;

  ShelfService(this._shelvesDao);

  Future<void> ensureDefaultShelves() async {
    final allShelves = await _shelvesDao.getAllShelves().get();
    final hasFavorites = allShelves.any((s) => s.name.toLowerCase() == 'favorites');

    if (!hasFavorites) {
      await _shelvesDao.createShelf(
        const ShelvesCompanion(
          name: Value('Favorites'),
          color: Value('red'),
          icon: Value('favorite'),
          description: Value('Your all-time favorite fics'),
        ),
      );
    }
  }

  Selectable<Shelf> watchShelves() => _shelvesDao.getAllShelves();

  Future<Shelf> createShelf({
    required String name,
    String? color,
    String? description,
    String? emoji,
    String? icon,
  }) {
    return _shelvesDao.createShelf(
      ShelvesCompanion(
        name: Value(name),
        color: Value(color),
        description: Value(description),
        emoji: Value(emoji),
        icon: Value(icon),
      ),
    );
  }

  Future<Shelf?> updateShelf({
    required String id,
    String? name,
    String? color,
    String? description,
    String? emoji,
    String? icon,
  }) {
    return _shelvesDao.updateShelf(
      ShelvesCompanion(
        id: Value(id),
        name: name != null ? Value(name) : const Value.absent(),
        color: color != null ? Value(color) : const Value.absent(),
        description: description != null ? Value(description) : const Value.absent(),
        emoji: emoji != null ? Value(emoji) : const Value.absent(),
        icon: icon != null ? Value(icon) : const Value.absent(),
      ),
    );
  }

  Future<Shelf?> deleteShelf(String id) => _shelvesDao.deleteShelf(id);

  Future<void> assignFicToShelf(String ficId, String shelfId) =>
      _shelvesDao.assignFicToShelf(ficId, shelfId);

  Future<void> removeFicFromShelf(String ficId, String shelfId) =>
      _shelvesDao.removeFicFromShelf(ficId, shelfId);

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

  Selectable<Shelf> getShelvesForFic(String ficId) => _shelvesDao.getShelvesForFic(ficId);
}
