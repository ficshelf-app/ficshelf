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
      final shelf = await dao.createShelf(const ShelfCompanion(name: Value('Favorites')));

      expect(shelf.id.isNotEmpty, true);
      expect(shelf.name, 'Favorites');
    });

    test('creates shelf with optional fields', () async {
      final shelf = await dao.createShelf(
        const ShelfCompanion(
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
      await dao.createShelf(const ShelfCompanion(name: Value('Shelf 1')));
      final shelf2 = await dao.createShelf(const ShelfCompanion(name: Value('Shelf 2')));
      await dao.deleteShelf(shelf2.id);

      final results = await dao.getAllShelves().get();

      expect(results.length, 2);
      expect(results.first.name, 'Favorites');
      expect(results.last.name, 'Shelf 1');
    });
  });

  group('ShelvesDao - updateShelf', () {
    test('updates shelf name and modifiedAt', () async {
      final past = DateTime.now().toUtc().subtract(const Duration(seconds: 5));
      final shelf = await dao.createShelf(
        ShelfCompanion(name: const Value('Old Name'), modifiedAt: Value(past)),
      );
      final initialModifiedAt = shelf.modifiedAt;

      final updated = await dao.updateShelf(
        ShelfCompanion(id: Value(shelf.id), name: const Value('New Name')),
      );

      expect(updated!.name, 'New Name');
      expect(updated.modifiedAt.isAfter(initialModifiedAt), true);
    });
  });

  group('ShelvesDao - deleteShelf', () {
    test('soft-deletes shelf', () async {
      final shelf = await dao.createShelf(const ShelfCompanion(name: Value('To Delete')));

      await dao.deleteShelf(shelf.id);

      final all = await dao.getAllShelves().get();
      expect(all.length, 1);
      expect(all.first.name, 'Favorites');
    });
  });

  group('ShelvesDao - assignFicToShelf', () {
    test('associates a fic with a shelf', () async {
      final shelf = await dao.createShelf(const ShelfCompanion(name: Value('Favorites')));
      const ficId = 'test-fic-id';

      await dao.assignFicToShelf(ficId, shelf.id);

      final shelves = await dao.getShelvesForFic(ficId).get();
      expect(shelves.length, 1);
      expect(shelves.first.id, shelf.id);
    });

    test('handles multiple fics for one shelf', () async {
      final shelf = await dao.createShelf(const ShelfCompanion(name: Value('Favorites')));

      await dao.assignFicToShelf('fic-1', shelf.id);
      await dao.assignFicToShelf('fic-2', shelf.id);

      expect((await dao.getShelvesForFic('fic-1').get()).length, 1);
      expect((await dao.getShelvesForFic('fic-2').get()).length, 1);
    });
  });

  group('ShelvesDao - removeFicFromShelf', () {
    test('soft-deletes fic assignment', () async {
      final shelf = await dao.createShelf(const ShelfCompanion(name: Value('Favorites')));
      const ficId = 'test-fic-id';

      await dao.assignFicToShelf(ficId, shelf.id);
      await dao.removeFicFromShelf(ficId, shelf.id);

      final shelves = await dao.getShelvesForFic(ficId).get();
      expect(shelves.isEmpty, true);
    });
  });

  group('ShelvesDao - getShelvesForFic', () {
    test('returns all shelves assigned to a fic', () async {
      final shelf1 = await dao.createShelf(const ShelfCompanion(name: Value('Shelf 1')));
      final shelf2 = await dao.createShelf(const ShelfCompanion(name: Value('Shelf 2')));
      const ficId = 'test-fic-id';

      await dao.assignFicToShelf(ficId, shelf1.id);
      await dao.assignFicToShelf(ficId, shelf2.id);

      final shelves = await dao.getShelvesForFic(ficId).get();
      expect(shelves.length, 2);
      expect(shelves.any((s) => s.id == shelf1.id), true);
      expect(shelves.any((s) => s.id == shelf2.id), true);
    });
  });

  group('ShelvesDao - getAllShelvesWithFicCount', () {
    test('returns zero count for shelves with no fics', () async {
      await dao.createShelf(const ShelfCompanion(name: Value('Empty Shelf')));

      final results = await dao.getAllShelvesWithFicCount().get();

      expect(results.length, 2);
      expect(results.first.ficCount, 0);
      expect(results.last.ficCount, 0);
    });

    test('returns correct count for shelves with fics', () async {
      final shelf = await dao.createShelf(const ShelfCompanion(name: Value('Shelf 1')));

      await dao.assignFicToShelf('fic-1', shelf.id);
      await dao.assignFicToShelf('fic-2', shelf.id);
      await dao.assignFicToShelf('fic-3', shelf.id);

      final results = await dao.getAllShelvesWithFicCount().get();

      expect(results.length, 2);
      expect(results.last.ficCount, 3);
    });

    test('returns correct counts for multiple shelves', () async {
      final shelf1 = await dao.createShelf(const ShelfCompanion(name: Value('Shelf 1')));
      final shelf2 = await dao.createShelf(const ShelfCompanion(name: Value('Shelf 2')));

      await dao.assignFicToShelf('fic-1', shelf1.id);
      await dao.assignFicToShelf('fic-2', shelf1.id);
      await dao.assignFicToShelf('fic-3', shelf2.id);

      final results = await dao.getAllShelvesWithFicCount().get();

      expect(results.length, 3); // Include favorites
      final shelf1Result = results.firstWhere((r) => r.shelf.id == shelf1.id);
      final shelf2Result = results.firstWhere((r) => r.shelf.id == shelf2.id);
      expect(shelf1Result.ficCount, 2);
      expect(shelf2Result.ficCount, 1);
    });

    test('includes shelf data in result', () async {
      final shelf = await dao.createShelf(
        const ShelfCompanion(
          name: Value('My Shelf'),
          description: Value('A description'),
          color: Value('blue'),
        ),
      );

      final results = await dao.getShelfById(shelf.id).getSingleOrNull();

      expect(results, isNotNull);
      expect(results!.name, 'My Shelf');
      expect(results.description, 'A description');
      expect(results.color, 'blue');
    });
  });
}
