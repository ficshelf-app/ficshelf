import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:ficshelf/database/database.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/test_helpers.dart';

void main() {
  late Database db;

  setUp(() {
    db = createInMemoryDatabase();
  });

  tearDown(() async {
    await db.close();
  });

  group('Database backup import/export', () {
    test('exports fics, shelves, and shelf assignments in one payload', () async {
      final fic = await db.ficsDao.createFic(
        FicsCompanion.insert(
          title: 'Exported Fic',
          author: 'Author',
          words: 1234,
          status: .complete,
          readStatus: .reading,
          tags: const Value('["tag-a","tag-b"]'),
        ),
      );
      final shelf = await db.shelvesDao.createShelf(
        const ShelfCompanion(name: Value('Favorites'), icon: Value('favorite')),
      );
      await db.shelvesDao.assignFicToShelf(fic.id, shelf.id);

      final exported = await db.exportLibraryData();

      expect(exported['type'], 'ficshelf_backup');
      expect(exported['version'], 2);

      final fics = (exported['fics'] as List<dynamic>).cast<Map<String, dynamic>>();
      final shelves = (exported['shelves'] as List<dynamic>).cast<Map<String, dynamic>>();
      final assignments = (exported['fic_shelves'] as List<dynamic>).cast<Map<String, dynamic>>();

      expect(fics, hasLength(1));
      expect(fics.first['id'], fic.id);
      expect(fics.first['tags'], ['tag-a', 'tag-b']);

      expect(shelves, hasLength(1));
      expect(shelves.first['id'], shelf.id);
      expect(shelves.first['name'], 'Favorites');

      expect(assignments, hasLength(1));
      expect(assignments.first['fic_id'], fic.id);
      expect(assignments.first['shelf_id'], shelf.id);
    });

    test('imports structured backups with shelves and shelf assignments', () async {
      const ficId = 'b3e43dfb-0e53-405f-99dd-7df5c8d0dff3';
      const shelfId = '4ea7e51b-85f7-45c9-8d74-00ab3606b1c2';

      await db.importLibraryData({
        'type': 'ficshelf_backup',
        'version': 2,
        'fics': [
          {
            'id': ficId,
            'title': 'Imported Fic',
            'author': 'Author',
            'words': 5678,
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

      final importedFics = await db.select(db.fics).get();
      final importedShelves = await db.select(db.shelves).get();
      final importedAssignments = await db.select(db.ficShelves).get();
      final ficShelves = await db.shelvesDao.queryShelvesForFic(ficId).get();

      expect(importedFics, hasLength(1));
      expect(importedFics.first.id, ficId);
      expect(importedFics.first.tags, '["mystery"]');

      expect(importedShelves, hasLength(1));
      expect(importedShelves.first.id, shelfId);
      expect(importedShelves.first.name, 'Imported Shelf');

      expect(importedAssignments, hasLength(1));
      expect(ficShelves.map((shelf) => shelf.id), contains(shelfId));
    });

    test('keeps supporting legacy fic-only imports', () async {
      await db.importLibraryData([
        {
          'title': 'Legacy Fic',
          'author': 'Author',
          'words': 1000,
          'status': 'complete',
          'read_status': 'unread',
          'tags': ['legacy'],
        },
      ]);

      final importedFics = await db.select(db.fics).get();
      final importedShelves = await db.select(db.shelves).get();
      final importedAssignments = await db.select(db.ficShelves).get();

      expect(importedFics, hasLength(1));
      expect(importedFics.first.title, 'Legacy Fic');
      expect(importedShelves, isEmpty);
      expect(importedAssignments, isEmpty);
    });
  });
}
