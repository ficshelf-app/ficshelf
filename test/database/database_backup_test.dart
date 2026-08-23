import 'package:drift/drift.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/test_harness.dart';

void main() {
  late Database db;

  setUp(() {
    db = createInMemoryDatabase();
  });

  tearDown(() async {
    await db.close();
  });

  group('Database backup import/export', () {
    test('exports structured backup with fics, shelves, and assignments', () async {
      final fic = await db.ficsDao.createFic(
        createTestFicsCompanion(
          title: 'Exported Fic',
          tags: '["tag-a","tag-b"]',
          source: const Value('https://archiveofourown.org/works/1'),
        ),
      );
      final shelf = await db.shelvesDao.createShelf(
        createTestShelfCompanion(name: 'Favorites', icon: const Value('favorite')),
      );
      await db.shelvesDao.assignFicToShelf(fic.id, shelf.id);

      final exported = await db.exportLibraryData();

      expect(exported['type'], 'ficshelf_backup');
      expect(exported['version'], 2);
      expect(exported['exported_at'], isA<String>());

      final fics = (exported['fics'] as List<dynamic>).cast<Map<String, dynamic>>();
      final shelves = (exported['shelves'] as List<dynamic>).cast<Map<String, dynamic>>();
      final assignments = (exported['fic_shelves'] as List<dynamic>).cast<Map<String, dynamic>>();

      expect(fics, hasLength(1));
      expect(fics.single['id'], fic.id);
      expect(fics.single['tags'], ['tag-a', 'tag-b']);

      expect(shelves, hasLength(1));
      expect(shelves.single['id'], shelf.id);
      expect(shelves.single['icon'], 'favorite');

      expect(assignments, hasLength(1));
      expect(assignments.single['fic_id'], fic.id);
      expect(assignments.single['shelf_id'], shelf.id);
    });

    test('imports structured backup and legacy fic lists', () async {
      const ficId = '08efe2e3-3ddd-42d2-8caa-d2ba33839a74';
      const shelfId = '8f5d2d4e-3b2f-4c48-8ae2-6afdd8ef91e6';

      await db.importLibraryData({
        'type': 'ficshelf_backup',
        'version': 2,
        'fics': [
          {
            'id': ficId,
            'title': 'Imported Fic',
            'author': 'Author',
            'words': 1234,
            'status': 'complete',
            'read_status': 'unread',
            'tags': ['mystery'],
          },
        ],
        'shelves': [
          {'id': shelfId, 'name': 'Imported Shelf', 'icon': 'favorite'},
        ],
        'fic_shelves': [
          {'fic_id': ficId, 'shelf_id': shelfId},
        ],
      });

      expect(await db.select(db.fics).get(), hasLength(1));
      expect(await db.select(db.shelves).get(), hasLength(1));
      expect(await db.select(db.ficShelves).get(), hasLength(1));

      await db.delete(db.fics).go();
      await db.delete(db.shelves).go();
      await db.delete(db.ficShelves).go();

      await db.importLibraryData([
        {
          'title': 'Legacy Fic',
          'author': 'Author',
          'words': 999,
          'status': 'complete',
          'read_status': 'unread',
          'tags': ['legacy'],
        },
      ]);

      final importedFics = await db.select(db.fics).get();
      expect(importedFics, hasLength(1));
      expect(importedFics.single.title, 'Legacy Fic');
      expect(importedFics.single.tags, '["legacy"]');
    });

    test('throws FormatException for malformed top-level or nested payloads', () async {
      await expectLater(
        () => db.importLibraryData('not-a-backup'),
        throwsA(isA<FormatException>()),
      );

      await expectLater(
        () => db.importLibraryData({
          'fics': {'invalid': 'shape'},
        }),
        throwsA(isA<FormatException>()),
      );

      await expectLater(
        () => db.importLibraryData({
          'fics': ['not-an-object'],
        }),
        throwsA(isA<FormatException>()),
      );
    });
  });
}
