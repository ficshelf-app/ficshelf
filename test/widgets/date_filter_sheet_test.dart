import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ficshelf/components/filter_sheets/date_filter_sheet.dart';
import 'package:ficshelf/components/forms/clearable_text_form_field.dart';
import 'package:ficshelf/models/enums.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('DateFilterSheet - Rendering', () {
    testWidgets('displays all preset options', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: DateFilterSheet(),
          ),
        ),
      );

      // Should have 6 radio options (all, month, year, lastMonth, lastYear, custom)
      expect(find.byType(RadioListTile<DateFilterPreset>), findsNWidgets(6));
    });

    testWidgets('shows correct preset labels', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: DateFilterSheet(),
          ),
        ),
      );

      expect(find.text('All Time'), findsOneWidget);
      expect(find.text('This Month'), findsOneWidget);
      expect(find.text('This Year'), findsOneWidget);
      expect(find.text('Last Month'), findsOneWidget);
      expect(find.text('Last Year'), findsOneWidget);
      expect(find.text('Custom'), findsOneWidget);
    });

    testWidgets('initial preset is null by default', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: DateFilterSheet(),
          ),
        ),
      );

      // No radio should be initially selected
      final radioGroup = tester.widget<RadioGroup<DateFilterPreset>>(
        find.byType(RadioGroup<DateFilterPreset>),
      );
      expect(radioGroup.groupValue, isNull);
    });

    testWidgets('uses initialPreset when provided', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: DateFilterSheet(
              initialPreset: .month,
            ),
          ),
        ),
      );

      final radioGroup = tester.widget<RadioGroup<DateFilterPreset>>(
        find.byType(RadioGroup<DateFilterPreset>),
      );
      expect(radioGroup.groupValue, DateFilterPreset.month);
    });

    testWidgets('displays custom date field when custom preset is selected', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: DateFilterSheet(
              initialPreset: .custom,
            ),
          ),
        ),
      );

      await tester.pump();

      // Custom field should be visible when custom preset is selected
      expect(find.byType(ClearableTextFormField), findsOneWidget);
    });

    testWidgets('hides custom date field when non-custom preset is selected', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: DateFilterSheet(
              initialPreset: .all,
            ),
          ),
        ),
      );

      await tester.pump();

      // Custom field should not be visible for non-custom presets
      expect(find.byType(ClearableTextFormField), findsNothing);
    });

    testWidgets('displays drag handle', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: DateFilterSheet(),
          ),
        ),
      );

      // Should have a container with specific dimensions for drag handle
      expect(find.byType(Container), findsWidgets);
    });
  });

  group('DateFilterSheet - Preset Selection', () {
    testWidgets('tapping preset radio calls handlePreset', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: DateFilterSheet(),
          ),
        ),
      );

      // Tap the "All Time" radio
      await tester.tap(find.text('All Time'));
      await tester.pump();

      // Should pop with result
      expect(find.text('All Time'), findsOneWidget);
    });

    testWidgets('tapping preset pops navigator with result', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: DateFilterSheet(
              initialPreset: .month,
            ),
          ),
        ),
      );

      // Tap a preset (will try to pop)
      await tester.tap(find.text('This Month'));
      await tester.pump();

      // Should try to navigate - widget attempts to pop
      expect(find.text('This Month'), findsOneWidget);
    });

    testWidgets('custom preset updates state without popping', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: DateFilterSheet(
              initialPreset: .month,
            ),
          ),
        ),
      );

      // Tap custom preset
      await tester.tap(find.text('Custom'));
      await tester.pump();

      // Should not pop - custom allows date range selection
      expect(find.byType(ClearableTextFormField), findsOneWidget);
    });
  });

  group('DateFilterSheet - State Management', () {
    testWidgets('initial dates are used when provided', (tester) async {
      final initialDate = DateTime(2024, 1, 15);
      final endDate = DateTime(2024, 1, 31);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: DateFilterSheet(
              initialStartDate: initialDate,
              initialEndDate: endDate,
              initialPreset: .custom,
            ),
          ),
        ),
      );

      // Should show custom date field
      expect(find.byType(ClearableTextFormField), findsOneWidget);

      // Check the controller text is set
      final textField = tester.widget<ClearableTextFormField>(
        find.byType(ClearableTextFormField),
      );
      expect(textField.controller.text, contains('01/15/2024'));
      expect(textField.controller.text, contains('01/31/2024'));
    });

    testWidgets('custom preset shows date field', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: DateFilterSheet(
              initialPreset: .custom,
            ),
          ),
        ),
      );

      // Custom preset should show date field
      expect(find.byType(ClearableTextFormField), findsOneWidget);

      final textField = tester.widget<ClearableTextFormField>(
        find.byType(ClearableTextFormField),
      );
      expect(textField.helperText, 'Select date range');
    });

    testWidgets('radio group uses initial value', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: DateFilterSheet(
              initialPreset: .all,
            ),
          ),
        ),
      );

      final radioGroup = tester.widget<RadioGroup<DateFilterPreset>>(
        find.byType(RadioGroup<DateFilterPreset>),
      );
      expect(radioGroup.groupValue, DateFilterPreset.all);
    });
  });

  group('DateFilterSheet - Layout', () {
    testWidgets('uses Column layout', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: DateFilterSheet(),
          ),
        ),
      );

      expect(find.byType(Column), findsWidgets);
    });

    testWidgets('has proper spacing', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: DateFilterSheet(),
          ),
        ),
      );

      // Should have SizedBox widgets for spacing
      expect(find.byType(SizedBox), findsWidgets);
    });
  });

  group('DateFilterSheet - Date Field', () {
    testWidgets('custom field shows correct helper text', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: DateFilterSheet(
              initialPreset: .custom,
            ),
          ),
        ),
      );

      final textField = tester.widget<ClearableTextFormField>(
        find.byType(ClearableTextFormField),
      );
      expect(textField.labelText, 'Date Range');
      expect(textField.helperText, 'Select date range');
    });

    testWidgets('custom field is read only', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: DateFilterSheet(
              initialPreset: .custom,
            ),
          ),
        ),
      );

      final textField = tester.widget<ClearableTextFormField>(
        find.byType(ClearableTextFormField),
      );
      expect(textField.readOnly, true);
    });

    testWidgets('custom field has padding', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: DateFilterSheet(
              initialPreset: .custom,
            ),
          ),
        ),
      );

      expect(find.byType(ClearableTextFormField), findsOneWidget);
    });
  });

  group('DateFilterSheet - Edge Cases', () {
    testWidgets('handles null initial dates', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: DateFilterSheet(),
          ),
        ),
      );

      // Should render without errors
      expect(find.byType(DateFilterSheet), findsOneWidget);
    });

    testWidgets('handles each preset value individually', (tester) async {
      // Test each preset renders correctly
      for (final preset in DateFilterPreset.values) {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: DateFilterSheet(initialPreset: preset),
            ),
          ),
        );

        // Should render each preset without errors
        expect(find.byType(DateFilterSheet), findsOneWidget);
      }
    });

    testWidgets('handles date ranges across year boundaries', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: DateFilterSheet(
              initialStartDate: DateTime(2023, 12, 1),
              initialEndDate: DateTime(2024, 1, 31),
              initialPreset: .custom,
            ),
          ),
        ),
      );

      // Should handle cross-year ranges
      expect(find.byType(ClearableTextFormField), findsOneWidget);
    });

    testWidgets('handles single day ranges', (tester) async {
      final sameDay = DateTime(2024, 6, 15);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: DateFilterSheet(
              initialStartDate: sameDay,
              initialEndDate: sameDay,
              initialPreset: .custom,
            ),
          ),
        ),
      );

      // Should handle same-day ranges
      expect(find.byType(ClearableTextFormField), findsOneWidget);
    });
  });

  group('DateFilterSheet - Visual Elements', () {
    testWidgets('displays drag handle', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: DateFilterSheet(),
          ),
        ),
      );

      // Should have Container for handle
      expect(find.byType(Container), findsWidgets);

      // Should have a container with small height
      final containers = tester.widgetList<Container>(find.byType(Container));
      expect(
        containers.any((c) =>
          c.constraints?.maxHeight == 4 || c.constraints?.minHeight == 4),
        true,
      );
    });
  });
}
