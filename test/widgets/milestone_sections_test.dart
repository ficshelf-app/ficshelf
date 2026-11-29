import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/theme/themes.dart';
import 'package:ficshelf/features/milestones/milestone.dart';
import 'package:ficshelf/features/milestones/widgets/milestone_detail_sheet.dart';
import 'package:ficshelf/features/milestones/widgets/milestone_sections.dart';
import 'package:ficshelf/features/milestones/widgets/milestones_progress.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('shows progress on locked milestones and the unlock date on unlocked ones', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 20000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    final unlockedAt = DateTime.utc(2024, 1, 15, 12);

    await tester.pumpWidget(
      M3ETheme(
        data: Themes.m3e,
        child: MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: MilestoneSections(
                unlocks: {
                  'fics_1': MilestoneUnlock(
                    milestoneId: 'fics_1',
                    unlockedAt: unlockedAt,
                    seenAt: unlockedAt,
                    modifiedAt: unlockedAt,
                  ),
                },
                stats: MilestoneStats({MilestoneMetric.totalFicCount.key: 10}),
              ),
            ),
          ),
        ),
      ),
    );

    expect(find.text('10 / 25'), findsOneWidget);
    expect(find.text(DateFormat.yMMMd().format(unlockedAt.toLocal())), findsOneWidget);
  });

  testWidgets(
    'orders unlocked newest first and locked by progress, keeping catalog order on ties',
    (tester) async {
      tester.view.physicalSize = const Size(1000, 20000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
      MilestoneUnlock unlock(String id, DateTime at) =>
          MilestoneUnlock(milestoneId: id, unlockedAt: at, seenAt: at, modifiedAt: at);

      await tester.pumpWidget(
        M3ETheme(
          data: Themes.m3e,
          child: MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: MilestoneSections(
                  unlocks: {
                    'fics_1': unlock('fics_1', DateTime.utc(2024)),
                    'shelf_25': unlock('shelf_25', DateTime.utc(2024, 2)),
                  },
                  stats: MilestoneStats({MilestoneMetric.finishedCount.key: 9}),
                ),
              ),
            ),
          ),
        ),
      );

      double top(String title) => tester.getTopLeft(find.text(title)).dy;
      final titles = [
        'Respectable Shelf',
        'First Fiction',
        'Growing Library',
        'Devoted Reader',
        'Triple Digits',
        'The Hoarder',
      ];

      expect([...titles]..sort((a, b) => top(a).compareTo(top(b))), titles);
    },
  );

  testWidgets('tapping a milestone opens detail sheet with morphing seal and exact progress', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 20000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    final unlockedAt = DateTime.utc(2024, 3, 20, 14, 30);

    await tester.pumpWidget(
      M3ETheme(
        data: Themes.m3e,
        child: MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: Column(
                children: [
                  const MilestonesProgress(unlockedCount: 1, totalCount: 25, newCount: 1),
                  MilestoneSections(
                    unlocks: {
                      'fics_1': MilestoneUnlock(
                        milestoneId: 'fics_1',
                        unlockedAt: unlockedAt,
                        modifiedAt: unlockedAt,
                      ),
                    },
                    stats: MilestoneStats({MilestoneMetric.totalFicCount.key: 10}),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('1'), findsOneWidget);

    await tester.tap(find.text('Respectable Shelf'));
    await tester.pumpAndSettle();

    expect(find.byType(MilestoneDetailSheet), findsOneWidget);
    expect(find.text('10 / 25'), findsAtLeastNWidgets(1));
    expect(
      find.descendant(
        of: find.byType(MilestoneDetailSheet),
        matching: find.byType(M3EProgressIndicator),
      ),
      findsOneWidget,
    );

    Navigator.of(tester.element(find.byType(MilestoneDetailSheet))).pop();
    await tester.pumpAndSettle();

    await tester.tap(find.text('First Fiction'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(find.byType(MilestoneDetailSheet), findsOneWidget);
    expect(find.text('Unlocked'), findsAtLeastNWidgets(1));
    expect(find.text(DateFormat.yMMMd().add_jm().format(unlockedAt.toLocal())), findsOneWidget);

    Navigator.of(tester.element(find.byType(MilestoneDetailSheet))).pop();
    await tester.pumpAndSettle();

    await tester.tap(find.textContaining('secret milestone'));
    await tester.pumpAndSettle();
    expect(find.byType(MilestoneDetailSheet), findsNothing);
  });
}
