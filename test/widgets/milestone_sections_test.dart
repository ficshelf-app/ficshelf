import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/theme/themes.dart';
import 'package:ficshelf/features/milestones/milestone.dart';
import 'package:ficshelf/features/milestones/widgets/milestone_sections.dart';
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
}
