import 'package:ficshelf/features/milestones/catalog/catalog.dart';
import 'package:ficshelf/features/milestones/milestone.dart';
import 'package:ficshelf/features/milestones/milestone_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final stats = MilestoneStats({
    MilestoneMetric.totalFicCount.key: 30,
    MilestoneMetric.finishedCount.key: 10,
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('MilestoneService', () {
    test('unlocks exactly the milestones whose targets the stats meet', () {
      final unlocked = kAllMilestones.where((m) => m.isUnlocked(stats)).map((m) => m.id);

      expect(unlocked.toSet(), equals({'fics_1', 'fics_10', 'shelf_25'}));
    });

    test('loads persisted seen IDs and filters unlocked milestones to unseen only', () async {
      SharedPreferences.setMockInitialValues({
        'seenMilestones': ['fics_1'],
      });
      final service = await MilestoneService.create();

      final unlocked = service.checkUnlocked(stats);

      expect(service.isSeen('fics_1'), true);
      expect(unlocked, contains('shelf_25'));
      expect(unlocked, contains('fics_10'));
      expect(unlocked, isNot(contains('fics_1')));
    });

    test('markSeen and markSeenAll persist values', () async {
      final service = await MilestoneService.create();

      await service.markSeen('fics_1');
      await service.markSeenAll(['shelf_25', 'fics_10']);

      final prefs = await SharedPreferences.getInstance();
      final seen = prefs.getStringList('seenMilestones')!;
      expect(seen, containsAll(['fics_1', 'shelf_25', 'fics_10']));
    });
  });
}
