import 'package:ficshelf/core/theme/themes.dart';
import 'package:ficshelf/core/utils/app_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Future<void> showToast(WidgetTester tester) async {
    await tester.pumpWidget(
      M3ETheme(
        data: Themes.m3e,
        child: MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => M3EButton(
                onPressed: () => AppNotifications.show(context, 'Saved'),
                child: const Text('Show'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Show'));
    await tester.pumpAndSettle();
    expect(find.text('Saved'), findsOneWidget);
  }

  testWidgets('a sideways swipe dismisses a toast', (tester) async {
    await showToast(tester);

    await tester.fling(find.text('Saved'), const Offset(-300, 0), 1000);
    await tester.pumpAndSettle();

    expect(find.text('Saved'), findsNothing);
  });

  testWidgets('a downward swipe leaves a toast in place', (tester) async {
    await showToast(tester);

    await tester.fling(find.text('Saved'), const Offset(0, 300), 1000);
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Saved'), findsOneWidget);
  });
}
