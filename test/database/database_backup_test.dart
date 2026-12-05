import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' hide isNotNull, isNull;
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
          pairings: '["A/B"]',
          fandoms: '["F"]',
          characters: '["C"]',
          source: const Value('https://archiveofourown.org/works/1'),
        ),
      );
      final shelf = await db.shelvesDao.createShelf(
        createTestShelfCompanion(name: 'Favorites', icon: const Value('favorite')),
      );
      await db.shelvesDao.assignFicToShelf(fic.id, shelf.id);

      final exported = await db.exportLibraryData();

      expect(exported['type'], 'ficshelf_backup');
      expect(exported['version'], 3);
      expect(exported['exported_at'], isA<String>());

      final fics = (exported['fics'] as List<dynamic>).cast<Map<String, dynamic>>();
      final shelves = (exported['shelves'] as List<dynamic>).cast<Map<String, dynamic>>();
      final assignments = (exported['fic_shelves'] as List<dynamic>).cast<Map<String, dynamic>>();

      expect(fics, hasLength(1));
      expect(fics.single['id'], fic.id);
      expect(fics.single['tags'], ['tag-a', 'tag-b']);
      expect(fics.single['pairings'], ['A/B']);
      expect(fics.single['fandoms'], ['F']);
      expect(fics.single['characters'], ['C']);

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
            'pairings': ['A/B'],
            'fandoms': ['F'],
            'characters': ['C'],
          },
        ],
        'shelves': [
          {'id': shelfId, 'name': 'Imported Shelf', 'icon': 'favorite'},
        ],
        'fic_shelves': [
          {'fic_id': ficId, 'shelf_id': shelfId},
        ],
      });

      final imported = await db.select(db.fics).getSingle();
      expect(imported.pairings, '["A/B"]');
      expect(imported.fandoms, '["F"]');
      expect(imported.characters, '["C"]');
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
      expect(importedFics.single.pairings, '[]');
      expect(importedFics.single.fandoms, '[]');
    });

    test('restoring a backup after clearing the library keeps shelf assignments', () async {
      final fic = await db.ficsDao.createFic(createTestFicsCompanion(title: 'Shelved'));
      final shelf = await db.shelvesDao.createShelf(createTestShelfCompanion());
      await db.shelvesDao.assignFicToShelf(fic.id, shelf.id);
      final exported = jsonDecode(jsonEncode(await db.exportLibraryData()));
      await db.ficsDao.deleteAllFics();

      await db.importLibraryData(exported);

      final restored = await db.select(db.fics).getSingle();
      final assignment = await db.select(db.ficShelves).getSingle();
      expect(restored.id, isNot(fic.id));
      expect(assignment.ficId, restored.id);
      expect(assignment.shelfId, shelf.id);
    });

    test('restores milestone unlocks with their timestamps and seen state', () async {
      await db.milestonesDao.insertUnlocks(['fics_1', 'fics_10'], DateTime.utc(2024));
      await db.milestonesDao.markSeen(['fics_1']);
      final original = await db.milestonesDao.queryUnlocks().get();

      final exported = jsonDecode(jsonEncode(await db.exportLibraryData()));
      await db.ficsDao.deleteAllFics();
      expect(await db.milestonesDao.queryUnlocks().get(), isEmpty);
      await db.importLibraryData(exported);

      expect(await db.milestonesDao.queryUnlocks().get(), original);
      expect(original.firstWhere((u) => u.milestoneId == 'fics_1').seenAt, isNotNull);
    });

    test('keeps the earliest local unlock when importing an older backup', () async {
      await db.milestonesDao.insertUnlocks(['fics_1'], DateTime.utc(2024, 3));

      await db.importLibraryData({
        'milestone_unlocks': [
          {
            'milestone_id': 'fics_1',
            'unlocked_at': DateTime.utc(2024).toIso8601String(),
            'modified_at': DateTime.utc(2024).toIso8601String(),
          },
        ],
      });

      final unlock = (await db.milestonesDao.queryUnlocks().get()).single;
      expect(unlock.unlockedAt.isAtSameMomentAs(DateTime.utc(2024)), isTrue);
    });

    test('imports a v2 backup without milestone unlocks', () async {
      await db.milestonesDao.insertUnlocks(['fics_1'], DateTime.utc(2024));

      await db.importLibraryData({'type': 'ficshelf_backup', 'version': 2, 'fics': <Object>[]});

      expect(await db.milestonesDao.queryUnlocks().get(), hasLength(1));
    });

    for (final (file, unlockCount) in [
      ('v2_pre_data_model.json', 0),
      ('v3_pre_data_model.json', 1),
      ('v3_row_json.json', 1),
    ]) {
      test('imports the $file backup fixture', () async {
        await db.importLibraryData(
          jsonDecode(File('test/fixtures/backups/$file').readAsStringSync()),
        );

        final fic = await db.select(db.fics).getSingle();
        final shelf = await db.select(db.shelves).getSingle();
        final assignment = await db.select(db.ficShelves).getSingle();
        final unlocks = await db.milestonesDao.queryUnlocks().get();
        expect(assignment.ficId, fic.id);
        expect(assignment.shelfId, shelf.id);
        expect(fic.id, '08efe2e3-3ddd-42d2-8caa-d2ba33839a74');
        expect(shelf.id, '8f5d2d4e-3b2f-4c48-8ae2-6afdd8ef91e6');
        expect(unlocks, hasLength(unlockCount));
        for (final unlock in unlocks) {
          expect(unlock.unlockedAt.isAtSameMomentAs(DateTime.utc(2024)), isTrue);
        }
      });
    }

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
