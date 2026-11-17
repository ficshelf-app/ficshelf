import 'package:drift/drift.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/database/shelves_dao.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/test_harness.dart';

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

  group('ShelvesDao CRUD and assignments', () {
    test('creates, updates, counts, and tombstones deletes with assignment cleanup', () async {
      final shelf = await dao.createShelf(
        createTestShelfCompanion(
          name: 'Favorites',
          color: const Value('red'),
          icon: const Value('favorite'),
        ),
      );
      final fic = await db.ficsDao.createFic(createTestFicsCompanion(title: 'Assigned Fic'));
      await dao.assignFicToShelf(fic.id, shelf.id);

      final updated = await dao.updateShelf(
        ShelfCompanion(id: Value(shelf.id), name: const Value('Updated Favorites')),
      );
      expect(updated?.name, 'Updated Favorites');

      final withCount = await dao.getAllShelvesWithFicCount().get();
      expect(withCount.single.ficCount, 1);

      final deleted = await dao.deleteShelf(shelf.id);
      expect(deleted?.id, shelf.id);
      expect(await dao.getAllShelves().get(), isEmpty);

      final allShelves = await dao.getAllShelvesForSync();
      final allAssignments = await dao.getAllFicShelvesForSync();
      expect(allShelves.single.isDeleted, true);
      expect(allAssignments.single.isDeleted, true);
    });

    test('setFicShelves diffs target assignments and is idempotent', () async {
      final shelfA = await dao.createShelf(createTestShelfCompanion(name: 'A'));
      final shelfB = await dao.createShelf(createTestShelfCompanion(name: 'B'));
      final shelfC = await dao.createShelf(createTestShelfCompanion(name: 'C'));
      final fic = await db.ficsDao.createFic(createTestFicsCompanion(title: 'Shelfed Fic'));

      await dao.setFicShelves(fic.id, [shelfA.id, shelfB.id]);
      await dao.setFicShelves(fic.id, [shelfB.id, shelfC.id]);
      await dao.setFicShelves(fic.id, [shelfB.id, shelfC.id]);

      final assigned = await dao.queryShelvesForFic(fic.id).get();
      expect(assigned.map((shelf) => shelf.id).toSet(), {shelfB.id, shelfC.id});
      expect(await dao.getAllFicShelvesForSync(), hasLength(3));
    });
  });

  group('ShelvesDao browse queries', () {
    test('computes shelf stats and preview ordering while ignoring deleted fics', () async {
      final shelf = await dao.createShelf(createTestShelfCompanion(name: 'Browse Shelf'));
      final now = DateTime.now().toUtc();

      await db.ficsDao.createFic(
        createTestFicsCompanion(
          id: 'unread-fic',
          title: 'Unread',
          words: 100,
          readStatus: .unread,
          addedAt: now.subtract(const Duration(days: 4)),
        ),
      );
      await db.ficsDao.createFic(
        createTestFicsCompanion(
          id: 'reading-fic',
          title: 'Reading',
          words: 200,
          readStatus: .reading,
          addedAt: now.subtract(const Duration(days: 3)),
        ),
      );
      await db.ficsDao.createFic(
        createTestFicsCompanion(
          id: 'finished-fic',
          title: 'Finished',
          words: 300,
          readStatus: .finished,
          addedAt: now.subtract(const Duration(days: 2)),
        ),
      );
      await db.ficsDao.createFic(
        createTestFicsCompanion(
          id: 'deleted-fic',
          title: 'Deleted',
          words: 400,
          readStatus: .abandoned,
          isDeleted: true,
          addedAt: now.subtract(const Duration(days: 1)),
        ),
      );

      await db
          .into(db.ficShelves)
          .insert(
            FicShelfCompanion(
              ficId: const Value('unread-fic'),
              shelfId: Value(shelf.id),
              modifiedAt: Value(now.subtract(const Duration(hours: 4))),
            ),
          );
      await db
          .into(db.ficShelves)
          .insert(
            FicShelfCompanion(
              ficId: const Value('reading-fic'),
              shelfId: Value(shelf.id),
              modifiedAt: Value(now.subtract(const Duration(hours: 1))),
            ),
          );
      await db
          .into(db.ficShelves)
          .insert(
            FicShelfCompanion(
              ficId: const Value('finished-fic'),
              shelfId: Value(shelf.id),
              modifiedAt: Value(now.subtract(const Duration(hours: 2))),
            ),
          );
      await db
          .into(db.ficShelves)
          .insert(
            FicShelfCompanion(
              ficId: const Value('deleted-fic'),
              shelfId: Value(shelf.id),
              modifiedAt: Value(now.subtract(const Duration(hours: 3))),
            ),
          );

      final stats = await dao.queryShelfStats().get();
      final browseStats = stats.single;
      expect(browseStats.ficCount, 3);
      expect(browseStats.totalWords, 600);
      expect(browseStats.unreadCount, 1);
      expect(browseStats.readingCount, 1);
      expect(browseStats.finishedCount, 1);
      expect(browseStats.abandonedCount, 0);

      final preview = await dao.queryShelfPreviewFics(shelf.id).get();
      expect(preview.map((fic) => fic.id).toList(), ['reading-fic', 'finished-fic', 'unread-fic']);
    });

    test('keeps a shelf in browse data after its last fic is removed', () async {
      final shelf = await dao.createShelf(createTestShelfCompanion(name: 'Emptied Shelf'));
      final fic = await db.ficsDao.createFic(createTestFicsCompanion(title: 'Removed Fic'));
      await dao.assignFicToShelf(fic.id, shelf.id);
      await dao.removeFicFromShelf(fic.id, shelf.id);

      final stats = await dao.queryShelfStats().get();
      expect(stats.single.shelf.id, shelf.id);
      expect(stats.single.ficCount, 0);

      final browse = await dao.queryShelfBrowseData().first;
      expect(browse.single.previewFics, isEmpty);
    });

    test('counts only live assignments when a shelf also has removed fics', () async {
      final shelf = await dao.createShelf(createTestShelfCompanion(name: 'Mixed Shelf'));
      final kept = await db.ficsDao.createFic(createTestFicsCompanion(title: 'Kept Fic'));
      final removed = await db.ficsDao.createFic(createTestFicsCompanion(title: 'Removed Fic'));
      await dao.assignFicToShelf(kept.id, shelf.id);
      await dao.assignFicToShelf(removed.id, shelf.id);
      await dao.removeFicFromShelf(removed.id, shelf.id);

      final stats = await dao.queryShelfStats().getSingle();
      expect(stats.ficCount, 1);
    });

    test('queryShelfBrowseData stream updates after assignments change', () async {
      final shelf = await dao.createShelf(createTestShelfCompanion(name: 'Watched Shelf'));
      final initial = await dao.queryShelfBrowseData(previewLimit: 1).first;
      expect(initial, hasLength(1));
      expect(initial.single.stats.ficCount, 0);

      final fic = await db.ficsDao.createFic(
        createTestFicsCompanion(id: 'watched-fic', title: 'Watched Fic'),
      );
      final updatedFuture = dao
          .queryShelfBrowseData(previewLimit: 1)
          .firstWhere((items) => items.single.stats.ficCount == 1);
      await dao.assignFicToShelf(fic.id, shelf.id);

      final updated = await updatedFuture;

      expect(updated.single.previewFics.single.id, 'watched-fic');
    });
  });

  group('ShelvesDao import/export', () {
    test('imports shelves and fic assignments from snake_case and camelCase ids', () async {
      final fic = await db.ficsDao.createFic(
        createTestFicsCompanion(id: 'd95d7e2a-7df5-43b9-8e1d-fda7ffafcd9d', title: 'Imported Fic'),
      );
      await dao.importShelves([
        {
          'id': 'ddad1be5-6714-4688-85f3-8e82cc207ccb',
          'name': 'Imported Shelf',
          'icon': 'favorite',
        },
      ]);

      final shelfId = (await dao.getAllShelves().getSingle()).id;

      await dao.importFicShelves([
        {'fic_id': fic.id, 'shelf_id': shelfId},
        {'ficId': fic.id, 'shelfId': shelfId},
        {'fic_id': '', 'shelf_id': shelfId},
      ]);

      final assigned = await dao.queryShelvesForFic(fic.id).get();
      final exportedShelves = await dao.exportShelves();
      final exportedAssignments = await dao.exportFicShelves();

      expect(assigned, hasLength(1));
      expect(exportedShelves.single['icon'], 'favorite');
      expect(exportedAssignments.single['fic_id'], fic.id);
      expect(exportedAssignments.single['shelf_id'], shelfId);
    });
  });
}
