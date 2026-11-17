import 'package:drift/drift.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/utils/error_reporter.dart';
import 'package:ficshelf/features/milestones/milestone.dart';
import 'package:ficshelf/features/milestones/milestone_service.dart';
import 'package:ficshelf/features/milestones/milestone_stats_query.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/test_harness.dart';

void main() {
  late Database db;
  late MilestoneService service;

  setUp(() {
    db = createInMemoryDatabase();
    service = MilestoneService(db.ficsDao, db.milestonesDao, ErrorReporter());
  });

  tearDown(() async {
    await service.stop();
    await db.close();
  });

  Future<Map<String, MilestoneUnlock>> unlocksOnceContaining(String id) async {
    final unlocks = await db.milestonesDao
        .queryUnlocks()
        .watch()
        .firstWhere((unlocks) => unlocks.any((u) => u.milestoneId == id))
        .timeout(const Duration(seconds: 5));
    return {for (final unlock in unlocks) unlock.milestoneId: unlock};
  }

  group('MilestoneService', () {
    test('stores newly met milestones as unseen unlocks', () async {
      service.start();
      await db.ficsDao.createFic(
        createTestFicsCompanion(readStatus: .finished, finishedAt: Value(DateTime.now())),
      );

      final unlocks = await unlocksOnceContaining('fics_1');

      expect(unlocks.keys, contains('fics_1'));
      expect(unlocks.values.every((unlock) => unlock.seenAt == null), isTrue);
    });

    test('keeps an unlock after its fic is trashed and permanently deleted', () async {
      service.start();
      final fic = await db.ficsDao.createFic(createTestFicsCompanion());
      await unlocksOnceContaining('fics_1');

      await db.ficsDao.deleteFic(fic.id);
      await db.ficsDao.queryMilestoneStats().watchSingle().firstWhere(
        (stats) => stats[MilestoneMetric.totalFicCount] == 0,
      );
      await pumpEventQueue();
      expect(await unlocksOnceContaining('fics_1'), contains('fics_1'));

      await db.ficsDao.permanentlyDeleteFic(fic.id);
      await pumpEventQueue();
      expect(await unlocksOnceContaining('fics_1'), contains('fics_1'));
    });

    test('does not overwrite the time of an existing unlock', () async {
      final original = DateTime.utc(2020);
      await db.milestonesDao.insertUnlocks(['fics_1'], original);
      service.start();

      await db.ficsDao.createFic(createTestFicsCompanion(words: 120000, readStatus: .finished));
      final unlocks = await unlocksOnceContaining('words_100k');

      expect(unlocks['fics_1']!.unlockedAt.isAtSameMomentAs(original), isTrue);
    });
  });
}
