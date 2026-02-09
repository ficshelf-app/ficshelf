import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:ficshelf/database/database.dart';
import 'package:ficshelf/database/shelves_dao.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/test_helpers.dart';

void main() {
  late Database db;
  late ShelvesDao dao;

  setUp(() {
    db = createInMemoryDatabase();
    dao = db.shelvesDao;
  });

  tearDown(() async {
    await db.close();
  });

  group('ShelvesDao - createShelf', () {
    test('creates shelf with required name', () async {
      final shelf = await dao.createShelf(const ShelvesCompanion(name: Value('Favorites')));

      expect(shelf.id.isNotEmpty, true);
      expect(shelf.name, 'Favorites');
    });

    test('creates shelf with optional fields', () async {
      final shelf = await dao.createShelf(
        const ShelvesCompanion(
          name: Value('Favorites'),
          color: Value('red'),
          description: Value('My favs'),
        ),
      );

      expect(shelf.color, 'red');
      expect(shelf.description, 'My favs');
    });
  });

  group('ShelvesDao - watchAllShelves', () {
    test('returns only non-deleted shelves', () async {
      await dao.createShelf(const ShelvesCompanion(name: Value('Shelf 1')));
      final shelf2 = await dao.createShelf(const ShelvesCompanion(name: Value('Shelf 2')));
      await dao.deleteShelf(shelf2.id);

      final results = await dao.getAllShelves().get();

      expect(results.length, 1);
      expect(results.first.name, 'Shelf 1');
    });
  });

  group('ShelvesDao - updateShelf', () {
    test('updates shelf name and modifiedAt', () async {
      final past = DateTime.now().toUtc().subtract(const Duration(seconds: 5));
      final shelf = await dao.createShelf(
        ShelvesCompanion(name: const Value('Old Name'), modifiedAt: Value(past)),
      );
      final initialModifiedAt = shelf.modifiedAt;

      final updated = await dao.updateShelf(
        ShelvesCompanion(id: Value(shelf.id), name: const Value('New Name')),
      );

      expect(updated!.name, 'New Name');
      expect(updated.modifiedAt.isAfter(initialModifiedAt), true);
    });
  });

  group('ShelvesDao - deleteShelf', () {
    test('soft-deletes shelf', () async {
      final shelf = await dao.createShelf(const ShelvesCompanion(name: Value('To Delete')));

      await dao.deleteShelf(shelf.id);

      final all = await dao.getAllShelves().get();
      expect(all.isEmpty, true);
    });
  });

  group('ShelvesDao - assignFicToShelf', () {
    test('associates a fic with a shelf', () async {
      final shelf = await dao.createShelf(const ShelvesCompanion(name: Value('Favorites')));
      const ficId = 'test-fic-id';

      await dao.assignFicToShelf(ficId, shelf.id);

      final shelves = await dao.getShelvesForFic(ficId).get();
      expect(shelves.length, 1);
      expect(shelves.first.id, shelf.id);
    });

    test('handles multiple fics for one shelf', () async {
      final shelf = await dao.createShelf(const ShelvesCompanion(name: Value('Favorites')));

      await dao.assignFicToShelf('fic-1', shelf.id);
      await dao.assignFicToShelf('fic-2', shelf.id);

      expect((await dao.getShelvesForFic('fic-1').get()).length, 1);
      expect((await dao.getShelvesForFic('fic-2').get()).length, 1);
    });
  });

  group('ShelvesDao - removeFicFromShelf', () {
    test('soft-deletes fic assignment', () async {
      final shelf = await dao.createShelf(const ShelvesCompanion(name: Value('Favorites')));
      const ficId = 'test-fic-id';

      await dao.assignFicToShelf(ficId, shelf.id);
      await dao.removeFicFromShelf(ficId, shelf.id);

      final shelves = await dao.getShelvesForFic(ficId).get();
      expect(shelves.isEmpty, true);
    });
  });

  group('ShelvesDao - getShelvesForFic', () {
    test('returns all shelves assigned to a fic', () async {
      final shelf1 = await dao.createShelf(const ShelvesCompanion(name: Value('Shelf 1')));
      final shelf2 = await dao.createShelf(const ShelvesCompanion(name: Value('Shelf 2')));
      const ficId = 'test-fic-id';

      await dao.assignFicToShelf(ficId, shelf1.id);
      await dao.assignFicToShelf(ficId, shelf2.id);

      final shelves = await dao.getShelvesForFic(ficId).get();
      expect(shelves.length, 2);
      expect(shelves.any((s) => s.id == shelf1.id), true);
      expect(shelves.any((s) => s.id == shelf2.id), true);
    });
  });
}
