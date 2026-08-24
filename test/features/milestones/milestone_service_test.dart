import 'package:ficshelf/features/milestones/milestone.dart';
import 'package:ficshelf/features/milestones/milestone_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  MilestoneStats buildStats({int totalFicCount = 0, int finishedCount = 0}) {
    return MilestoneStats(
      totalFicCount: totalFicCount,
      finishedCount: finishedCount,
      unreadCount: 0,
      abandonedCount: 0,
      totalWordsRead: 0,
      uniqueAuthorsRead: 0,
      finishedOver100kWords: 0,
      finishedOver500kWords: 0,
      finishedOver1mWords: 0,
      finishedOver50Chapters: 0,
      finishedOver100Chapters: 0,
      finishedOver200Chapters: 0,
      ratedCount: 0,
      topRatedCount: 0,
      reviewedCount: 0,
      finishedAo3Count: 0,
      finishedFfnCount: 0,
      ongoingReadingCount: 0,
      maxFicsPerDay: 0,
      finishedShortFics: 0,
      finishedSameDay: 0,
      maxFicsSameAuthor: 0,
      shelfCount: 0,
      finishedPastMidnight: 0,
      finishedEarlyMorning: 0,
      finishedOnWeekend: 0,
      finishedOnNewYear: 0,
      finishedOnValentines: 0,
      finishedOnHalloween: 0,
      finishedOnChristmas: 0,
      finishedOnNye: 0,
      finishedOnStPatricks: 0,
      finishedOnAprilFools: 0,
    );
  }

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('MilestoneService', () {
    test('loads persisted seen IDs and filters unlocked milestones to unseen only', () async {
      SharedPreferences.setMockInitialValues({
        'seenMilestones': ['fics_1'],
      });
      final service = await MilestoneService.create();

      final unlocked = service.checkUnlocked(buildStats(totalFicCount: 30, finishedCount: 10));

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
