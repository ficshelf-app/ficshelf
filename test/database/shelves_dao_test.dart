import 'dart:async';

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

      expect(results.length, 1);
      expect(results.first.name, 'Shelf 1');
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
    test('deletes shelf and removes fic assignments', () async {
      final shelf = await dao.createShelf(const ShelfCompanion(name: Value('To Delete')));
      await db
          .into(db.fics)
          .insert(
            FicsCompanion.insert(
              id: const Value('fic-1'),
              title: 'Assigned Fic',
              author: 'Author',
              words: 1000,
              status: .complete,
              readStatus: .unread,
            ),
          );
      await dao.assignFicToShelf('fic-1', shelf.id);

      await dao.deleteShelf(shelf.id);

      final all = await dao.getAllShelves().get();
      final assignments = await db.select(db.ficShelves).get();
      expect(all.length, 0);
      expect(assignments, isEmpty);
    });
  });

  group('ShelvesDao - assignFicToShelf', () {
    test('associates a fic with a shelf', () async {
      final shelf = await dao.createShelf(const ShelfCompanion(name: Value('Favorites')));
      const ficId = 'test-fic-id';

      await dao.assignFicToShelf(ficId, shelf.id);

      final shelves = await dao.queryShelvesForFic(ficId).get();
      expect(shelves.length, 1);
      expect(shelves.first.id, shelf.id);
    });

    test('handles multiple fics for one shelf', () async {
      final shelf = await dao.createShelf(const ShelfCompanion(name: Value('Favorites')));

      await dao.assignFicToShelf('fic-1', shelf.id);
      await dao.assignFicToShelf('fic-2', shelf.id);

      expect((await dao.queryShelvesForFic('fic-1').get()).length, 1);
      expect((await dao.queryShelvesForFic('fic-2').get()).length, 1);
    });
  });

  group('ShelvesDao - removeFicFromShelf', () {
    test('soft-deletes fic assignment', () async {
      final shelf = await dao.createShelf(const ShelfCompanion(name: Value('Favorites')));
      const ficId = 'test-fic-id';

      await dao.assignFicToShelf(ficId, shelf.id);
      await dao.removeFicFromShelf(ficId, shelf.id);

      final shelves = await dao.queryShelvesForFic(ficId).get();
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

      final shelves = await dao.queryShelvesForFic(ficId).get();
      expect(shelves.length, 2);
      expect(shelves.any((s) => s.id == shelf1.id), true);
      expect(shelves.any((s) => s.id == shelf2.id), true);
    });
  });

  group('ShelvesDao - getAllShelvesWithFicCount', () {
    test('returns zero count for shelves with no fics', () async {
      await dao.createShelf(const ShelfCompanion(name: Value('Empty Shelf')));

      final results = await dao.getAllShelvesWithFicCount().get();

      expect(results.length, 1);
      expect(results.first.ficCount, 0);
    });

    test('returns correct count for shelves with fics', () async {
      final shelf = await dao.createShelf(const ShelfCompanion(name: Value('Shelf 1')));

      await dao.assignFicToShelf('fic-1', shelf.id);
      await dao.assignFicToShelf('fic-2', shelf.id);
      await dao.assignFicToShelf('fic-3', shelf.id);

      final results = await dao.getAllShelvesWithFicCount().get();

      expect(results.length, 1);
      expect(results.first.ficCount, 3);
    });

    test('returns correct counts for multiple shelves', () async {
      final shelf1 = await dao.createShelf(const ShelfCompanion(name: Value('Shelf 1')));
      final shelf2 = await dao.createShelf(const ShelfCompanion(name: Value('Shelf 2')));

      await dao.assignFicToShelf('fic-1', shelf1.id);
      await dao.assignFicToShelf('fic-2', shelf1.id);
      await dao.assignFicToShelf('fic-3', shelf2.id);

      final results = await dao.getAllShelvesWithFicCount().get();

      expect(results.length, 2);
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

  group('ShelvesDao - getShelfBrowseStats', () {
    test('returns zeroed stats for empty shelves', () async {
      final shelf = await dao.createShelf(const ShelfCompanion(name: Value('Empty Shelf')));

      final results = await dao.queryShelfStats().get();
      final stats = results.firstWhere((result) => result.shelf.id == shelf.id);

      expect(stats.ficCount, 0);
      expect(stats.totalWords, 0);
      expect(stats.unreadCount, 0);
      expect(stats.readingCount, 0);
      expect(stats.finishedCount, 0);
      expect(stats.abandonedCount, 0);
    });

    test('excludes deleted fics from counts and totals', () async {
      final shelf = await dao.createShelf(const ShelfCompanion(name: Value('Browse Shelf')));
      await db
          .into(db.fics)
          .insert(
            FicsCompanion.insert(
              id: const Value('active-fic'),
              title: 'Active',
              author: 'Author',
              words: 1500,
              status: .complete,
              readStatus: .finished,
            ),
          );
      await db
          .into(db.fics)
          .insert(
            FicsCompanion.insert(
              id: const Value('deleted-fic'),
              title: 'Deleted',
              author: 'Author',
              words: 9000,
              status: .complete,
              readStatus: .unread,
              isDeleted: const Value(true),
            ),
          );
      await dao.assignFicToShelf('active-fic', shelf.id);
      await dao.assignFicToShelf('deleted-fic', shelf.id);

      final results = await dao.queryShelfStats().get();
      final stats = results.firstWhere((result) => result.shelf.id == shelf.id);

      expect(stats.ficCount, 1);
      expect(stats.totalWords, 1500);
      expect(stats.finishedCount, 1);
      expect(stats.unreadCount, 0);
    });

    test('reports correct per-status counts across shelves', () async {
      final shelf = await dao.createShelf(const ShelfCompanion(name: Value('Status Shelf')));
      await db
          .into(db.fics)
          .insert(
            FicsCompanion.insert(
              id: const Value('unread-fic'),
              title: 'Unread',
              author: 'Author',
              words: 100,
              status: .complete,
              readStatus: .unread,
            ),
          );
      await db
          .into(db.fics)
          .insert(
            FicsCompanion.insert(
              id: const Value('reading-fic'),
              title: 'Reading',
              author: 'Author',
              words: 200,
              status: .ongoing,
              readStatus: .reading,
            ),
          );
      await db
          .into(db.fics)
          .insert(
            FicsCompanion.insert(
              id: const Value('finished-fic'),
              title: 'Finished',
              author: 'Author',
              words: 300,
              status: .complete,
              readStatus: .finished,
            ),
          );
      await db
          .into(db.fics)
          .insert(
            FicsCompanion.insert(
              id: const Value('abandoned-fic'),
              title: 'Abandoned',
              author: 'Author',
              words: 400,
              status: .ongoing,
              readStatus: .abandoned,
            ),
          );

      await dao.assignFicToShelf('unread-fic', shelf.id);
      await dao.assignFicToShelf('reading-fic', shelf.id);
      await dao.assignFicToShelf('finished-fic', shelf.id);
      await dao.assignFicToShelf('abandoned-fic', shelf.id);

      final results = await dao.queryShelfStats().get();
      final stats = results.firstWhere((result) => result.shelf.id == shelf.id);

      expect(stats.ficCount, 4);
      expect(stats.totalWords, 1000);
      expect(stats.unreadCount, 1);
      expect(stats.readingCount, 1);
      expect(stats.finishedCount, 1);
      expect(stats.abandonedCount, 1);
    });
  });

  group('ShelvesDao - getShelfPreviewFics', () {
    test('returns at most 3 fics ordered by assignment recency', () async {
      final shelf = await dao.createShelf(const ShelfCompanion(name: Value('Preview Shelf')));
      final now = DateTime.now().toUtc();

      for (final fic in [
        createTestFicsCompanion(
          id: 'fic-1',
          title: 'Fic 1',
          addedAt: now.subtract(const Duration(days: 4)),
        ),
        createTestFicsCompanion(
          id: 'fic-2',
          title: 'Fic 2',
          addedAt: now.subtract(const Duration(days: 3)),
        ),
        createTestFicsCompanion(
          id: 'fic-3',
          title: 'Fic 3',
          addedAt: now.subtract(const Duration(days: 2)),
        ),
        createTestFicsCompanion(
          id: 'fic-4',
          title: 'Fic 4',
          addedAt: now.subtract(const Duration(days: 1)),
        ),
      ]) {
        await db.into(db.fics).insert(fic);
      }

      await db
          .into(db.ficShelves)
          .insert(
            FicShelfCompanion(
              ficId: const Value('fic-1'),
              shelfId: Value(shelf.id),
              modifiedAt: Value(now.subtract(const Duration(hours: 4))),
            ),
          );
      await db
          .into(db.ficShelves)
          .insert(
            FicShelfCompanion(
              ficId: const Value('fic-2'),
              shelfId: Value(shelf.id),
              modifiedAt: Value(now.subtract(const Duration(hours: 1))),
            ),
          );
      await db
          .into(db.ficShelves)
          .insert(
            FicShelfCompanion(
              ficId: const Value('fic-3'),
              shelfId: Value(shelf.id),
              modifiedAt: Value(now.subtract(const Duration(hours: 2))),
            ),
          );
      await db
          .into(db.ficShelves)
          .insert(
            FicShelfCompanion(
              ficId: const Value('fic-4'),
              shelfId: Value(shelf.id),
              modifiedAt: Value(now.subtract(const Duration(hours: 3))),
            ),
          );

      final preview = await dao.queryShelfPreviewFics(shelf.id).get();

      expect(preview.map((fic) => fic.id).toList(), ['fic-2', 'fic-3', 'fic-4']);
    });
  });

  group('ShelvesDao - watchShelfBrowseData', () {
    test('updates when shelf assignments change', () async {
      final shelf = await dao.createShelf(const ShelfCompanion(name: Value('Watched Shelf')));
      final stream = StreamIterator(dao.queryShelfBrowseData(previewLimit: 1));

      expect(await stream.moveNext(), isTrue);
      expect(stream.current.single.stats.ficCount, 0);
      expect(stream.current.single.previewFics, isEmpty);

      await db
          .into(db.fics)
          .insert(
            FicsCompanion.insert(
              id: const Value('watched-fic'),
              title: 'Watched Fic',
              author: 'Author',
              words: 500,
              status: .complete,
              readStatus: .reading,
            ),
          );
      await dao.assignFicToShelf('watched-fic', shelf.id);

      var receivedUpdatedBrowseData = false;
      while (await stream.moveNext()) {
        final browseData = stream.current.singleWhere((entry) => entry.stats.shelf.id == shelf.id);
        if (browseData.stats.ficCount == 1 && browseData.previewFics.single.id == 'watched-fic') {
          expect(browseData.stats.readingCount, 1);
          receivedUpdatedBrowseData = true;
          break;
        }
      }

      expect(receivedUpdatedBrowseData, isTrue);
      await stream.cancel();
    });
  });
}
