import 'dart:io';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/test_harness.dart';

void main() {
  group('MilestonesDao', () {
    late Database db;

    setUp(() {
      db = createInMemoryDatabase();
    });

    tearDown(() async {
      await db.close();
    });

    test('insertUnlocks keeps the original unlock time on later inserts', () async {
      final first = DateTime.utc(2024);
      await db.milestonesDao.insertUnlocks(['fics_1', 'shelf_25'], first);
      await db.milestonesDao.insertUnlocks(['fics_1', 'fics_10'], DateTime.utc(2025));

      final unlocks = {
        for (final u in await db.milestonesDao.queryUnlocks().get()) u.milestoneId: u,
      };

      expect(unlocks.keys, unorderedEquals(['fics_1', 'shelf_25', 'fics_10']));
      expect(unlocks['fics_1']!.unlockedAt.isAtSameMomentAs(first), isTrue);
      expect(unlocks['fics_10']!.unlockedAt.isAtSameMomentAs(DateTime.utc(2025)), isTrue);
      expect(unlocks['fics_1']!.seenAt, isNull);
    });

    test('markSeen only stamps unlocks that are still unseen', () async {
      await db.milestonesDao.insertUnlocks(['fics_1', 'fics_10'], DateTime.utc(2024));
      await db.milestonesDao.markSeen(['fics_1']);
      final firstSeenAt = (await db.milestonesDao.queryUnlocks().get())
          .singleWhere((u) => u.milestoneId == 'fics_1')
          .seenAt;

      await db.milestonesDao.markSeen(['fics_1']);

      final unlocks = {
        for (final u in await db.milestonesDao.queryUnlocks().get()) u.milestoneId: u,
      };
      expect(firstSeenAt, isNotNull);
      expect(unlocks['fics_1']!.seenAt, firstSeenAt);
      expect(unlocks['fics_10']!.seenAt, isNull);
    });
  });

  test('migrates a v3 database to v4 and keeps existing fics', () async {
    final dir = await Directory.systemTemp.createTemp('ficshelf_migration');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/ficshelf.db');
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

    final v3 = Database(NativeDatabase(file));
    final fic = await v3.ficsDao.createFic(createTestFicsCompanion(title: 'Survivor'));
    await v3.customStatement('DROP TABLE milestone_unlocks');
    for (final column in ['pairings', 'fandoms', 'characters']) {
      await v3.customStatement('ALTER TABLE fics DROP COLUMN $column');
    }
    await v3.customStatement('PRAGMA user_version = 3');
    await v3.close();

    final v4 = Database(NativeDatabase(file));
    addTearDown(v4.close);
    await v4.milestonesDao.insertUnlocks(['fics_1'], DateTime.utc(2024));

    expect((await v4.milestonesDao.queryUnlocks().get()).single.milestoneId, 'fics_1');
    expect((await v4.select(v4.fics).getSingle()).id, fic.id);
  });
}
