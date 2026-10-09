import 'package:ficshelf/core/theme/themes.dart';
import 'package:ficshelf/core/widgets/domain/date_filter_sheet.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  /// Pumps a host page that opens the sheet; returns a getter for the pop
  /// result (read it after interacting with the sheet).
  Future<Map<String, dynamic>? Function()> openSheet(WidgetTester tester) async {
    Map<String, dynamic>? popped;
    await tester.pumpWidget(
      M3ETheme(
        data: Themes.m3e,
        autoTheming: true,
        dynamicColoring: true,
        child: MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => Center(
                child: M3EButton(
                  onPressed: () async {
                    popped = await Navigator.of(context).push<Map<String, dynamic>>(
                      MaterialPageRoute<Map<String, dynamic>>(
                        builder: (_) => const Scaffold(
                          body: DateFilterSheet(
                            initialPreset: 'month',
                            initialStartDate: null,
                            initialEndDate: null,
                          ),
                        ),
                      ),
                    );
                  },
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    return () => popped;
  }

  testWidgets('calendar is always visible, anchored on the current month', (tester) async {
    await openSheet(tester);

    expect(find.byType(M3ECalendarDateRangePicker), findsOneWidget);
    final now = DateTime.now();
    final monthLabel = MaterialLocalizations.of(
      tester.element(find.byType(M3ECalendarDateRangePicker)),
    ).formatMonthYear(now);
    expect(find.text(monthLabel), findsOneWidget);
  });

  testWidgets('preset chip + Apply pops the preset without dates', (tester) async {
    final result = await openSheet(tester);

    await tester.tap(find.text('Last Year'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Apply Range'));
    await tester.pumpAndSettle();

    expect(result(), isNotNull);
    expect(result()!['preset'], 'last_year');
    expect(result()!.containsKey('startDate'), isFalse);
  });

  testWidgets('tapping a day switches the selection to custom', (tester) async {
    final result = await openSheet(tester);

    // Pick a preset, then tap a day — the custom chip takes over.
    await tester.tap(find.text('Last Year'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('10').first);
    await tester.pumpAndSettle();

    // Apply is disabled again: a fresh start tap cleared the end date.
    await tester.tap(find.text('Apply Range'));
    await tester.pumpAndSettle();
    expect(result(), isNull);

    // Complete the range and apply.
    await tester.tap(find.text('18').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Apply Range'));
    await tester.pumpAndSettle();

    expect(result(), isNotNull);
    expect(result()!['preset'], 'custom');
    expect(result()!['startDate'], isNotNull);
    expect(result()!['endDate'], isNotNull);
  });

  testWidgets('DateFilterSheet.show opens as modal bottom sheet and applies', (tester) async {
    Map<String, dynamic>? result;
    await tester.pumpWidget(
      M3ETheme(
        data: Themes.m3e,
        child: MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () async {
                  result = await DateFilterSheet.show(context: context, initialPreset: 'month');
                },
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    // Verify it renders inside a modal bottom sheet
    expect(find.byType(DateFilterSheet), findsOneWidget);
    expect(find.text('Filter by Date'), findsOneWidget);

    await tester.tap(find.text('This Month'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Apply Range'));
    await tester.pumpAndSettle();

    expect(result, isNotNull);
    expect(result!['preset'], 'month');
  });
}
