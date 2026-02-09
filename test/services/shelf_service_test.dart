import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:ficshelf/database/database.dart';
import 'package:ficshelf/database/shelves_dao.dart';
import 'package:ficshelf/services/shelf_service.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/test_helpers.dart';

void main() {
  late Database db;
  late ShelvesDao dao;
  late ShelfService service;

  setUp(() {
    db = createInMemoryDatabase();
    dao = db.shelvesDao;
    service = ShelfService(dao);
  });

  tearDown(() async {
    await db.close();
  });

  group('ShelfService - ensureDefaultShelves', () {
    test('creates Favorites shelf if it does not exist', () async {
      await service.ensureDefaultShelves();

      final shelves = await dao.getAllShelves().get();
      expect(shelves.length, 1);
      expect(shelves.first.name, 'Favorites');
    });

    test('does not create Favorites shelf if it already exists', () async {
      await dao.createShelf(const ShelvesCompanion(name: Value('Favorites')));

      await service.ensureDefaultShelves();

      final shelves = await dao.getAllShelves().get();
      expect(shelves.length, 1);
    });
  });

  group('ShelfService - CRUD', () {
    test('creates a shelf', () async {
      final shelf = await service.createShelf(name: 'New Shelf', color: 'blue');

      expect(shelf.name, 'New Shelf');
      expect(shelf.color, 'blue');
    });

    test('updates a shelf', () async {
      final shelf = await service.createShelf(name: 'Original');

      final updated = await service.updateShelf(id: shelf.id, name: 'Updated');

      expect(updated?.name, 'Updated');
    });

    test('deletes a shelf', () async {
      final shelf = await service.createShelf(name: 'To Delete');

      await service.deleteShelf(shelf.id);

      final shelves = await dao.getAllShelves().get();
      expect(shelves.isEmpty, true);
    });
  });

  group('ShelfService - Assignments', () {
    test('assigns and removes fic from shelf', () async {
      final shelf = await service.createShelf(name: 'Favorites');
      const ficId = 'fic-1';

      await service.assignFicToShelf(ficId, shelf.id);
      var shelves = await service.getShelvesForFic(ficId).get();
      expect(shelves.length, 1);

      await service.removeFicFromShelf(ficId, shelf.id);
      shelves = await service.getShelvesForFic(ficId).get();
      expect(shelves.isEmpty, true);
    });
  });
}
