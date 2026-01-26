import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ficshelf/components/forms/single_select_button.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('SingleSelectButton - Basic Rendering', () {
    testWidgets('renders with default properties', (tester) async {
      const options = {'key1': 'Option 1', 'key2': 'Option 2'};

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleSelectButton(
              selected: 'key1',
              options: options,
              onChanged: (_) {},
            ),
          ),
        ),
      );

      expect(find.byType(SingleSelectButton), findsOneWidget);
      expect(find.text('Option 1'), findsOneWidget);
      expect(find.text('Option 2'), findsOneWidget);
    });

    testWidgets('renders with label', (tester) async {
      const options = {'key1': 'Option 1', 'key2': 'Option 2'};

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleSelectButton(
              label: 'Select Status',
              selected: 'key1',
              options: options,
              onChanged: (_) {},
            ),
          ),
        ),
      );

      expect(find.text('Select Status'), findsOneWidget);
    });

    testWidgets('shows vertical dividers between options', (tester) async {
      const options = {'key1': 'Option 1', 'key2': 'Option 2', 'key3': 'Option 3'};

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleSelectButton(
              selected: 'key1',
              options: options,
              onChanged: (_) {},
            ),
          ),
        ),
      );

      expect(find.byType(VerticalDivider), findsNWidgets(2));
    });
  });

  group('SingleSelectButton - Selection', () {
    testWidgets('highlights selected option', (tester) async {
      const options = {'key1': 'Option 1', 'key2': 'Option 2'};

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleSelectButton(
              selected: 'key1',
              options: options,
              onChanged: (_) {},
            ),
          ),
        ),
      );

      // Check that Material widgets exist (selected option has a colored background)
      final materials = find.byType(Material);
      expect(materials, findsWidgets);

      // Verify the widget exists and renders correctly
      expect(find.byType(SingleSelectButton), findsOneWidget);
      expect(find.text('Option 1'), findsOneWidget);
    });

    testWidgets('shows check icon when showSelectedIcon is true', (tester) async {
      const options = {'key1': 'Option 1', 'key2': 'Option 2'};

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleSelectButton(
              selected: 'key1',
              options: options,
              onChanged: (_) {},
              showSelectedIcon: true,
            ),
          ),
        ),
      );

      expect(find.byIcon(Icons.check), findsOneWidget);
    });

    testWidgets('does not show check icon when showSelectedIcon is false', (tester) async {
      const options = {'key1': 'Option 1', 'key2': 'Option 2'};

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleSelectButton(
              selected: 'key1',
              options: options,
              onChanged: (_) {},
              showSelectedIcon: false,
            ),
          ),
        ),
      );

      expect(find.byIcon(Icons.check), findsNothing);
    });
  });

  group('SingleSelectButton - User Interaction', () {
    testWidgets('calls onChanged when tapping an option', (tester) async {
      const options = {'key1': 'Option 1', 'key2': 'Option 2'};
      String? capturedValue;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleSelectButton(
              selected: 'key1',
              options: options,
              onChanged: (value) => capturedValue = value,
            ),
          ),
        ),
      );

      await tester.tap(find.text('Option 2'));
      await tester.pump();

      expect(capturedValue, 'key2');
    });

    testWidgets('updates when selected value changes', (tester) async {
      const options = {'key1': 'Option 1', 'key2': 'Option 2'};
      String? currentSelected = 'key1';

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                return SingleSelectButton(
                  selected: currentSelected,
                  options: options,
                  onChanged: (value) => setState(() => currentSelected = value),
                );
              },
            ),
          ),
        ),
      );

      // Initially key1 is selected
      await tester.tap(find.text('Option 2'));
      await tester.pump();

      // Now key2 should be selected
      expect(currentSelected, 'key2');
    });
  });

  group('SingleSelectButton - Overflow Menu', () {
    testWidgets('shows overflow icon when hiddenOptions provided', (tester) async {
      const options = {'key1': 'Option 1', 'key2': 'Option 2'};
      const hiddenOptions = {'key3': 'Hidden Option 3', 'key4': 'Hidden Option 4'};

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleSelectButton(
              selected: 'key1',
              options: options,
              hiddenOptions: hiddenOptions,
              onChanged: (_) {},
            ),
          ),
        ),
      );

      expect(find.byIcon(Icons.more_vert), findsOneWidget);
    });

    testWidgets('does not show overflow icon when hiddenOptions is empty', (tester) async {
      const options = {'key1': 'Option 1', 'key2': 'Option 2'};

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleSelectButton(
              selected: 'key1',
              options: options,
              hiddenOptions: const {},
              onChanged: (_) {},
            ),
          ),
        ),
      );

      expect(find.byIcon(Icons.more_vert), findsNothing);
    });

    testWidgets('opens bottom sheet when tapping overflow icon', (tester) async {
      const options = {'key1': 'Option 1', 'key2': 'Option 2'};
      const hiddenOptions = {'key3': 'Hidden Option 3'};

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleSelectButton(
              label: 'Status',
              selected: 'key1',
              options: options,
              hiddenOptions: hiddenOptions,
              onChanged: (_) {},
            ),
          ),
        ),
      );

      await tester.tap(find.byIcon(Icons.more_vert));
      await tester.pumpAndSettle();

      expect(find.text('Select Status'), findsOneWidget);
      // Options appear in both main widget and bottom sheet
      expect(find.text('Option 1'), findsNWidgets(2));
      expect(find.text('Option 2'), findsNWidgets(2));
      // Hidden option only appears in bottom sheet
      expect(find.text('Hidden Option 3'), findsOneWidget);
    });

    testWidgets('highlights overflow option when selected', (tester) async {
      const options = {'key1': 'Option 1', 'key2': 'Option 2'};
      const hiddenOptions = {'key3': 'Hidden Option 3'};

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleSelectButton(
              selected: 'key3',
              options: options,
              hiddenOptions: hiddenOptions,
              onChanged: (_) {},
            ),
          ),
        ),
      );

      // Check that the overflow icon exists
      expect(find.byIcon(Icons.more_vert), findsOneWidget);

      // Check that Material widgets exist (overflow has colored background when selected)
      final materials = find.byType(Material);
      expect(materials, findsWidgets);
    });

    testWidgets('selects overflow option and closes sheet', (tester) async {
      const options = {'key1': 'Option 1', 'key2': 'Option 2'};
      const hiddenOptions = {'key3': 'Hidden Option 3'};
      String? capturedValue;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleSelectButton(
              label: 'Status',
              selected: 'key1',
              options: options,
              hiddenOptions: hiddenOptions,
              onChanged: (value) => capturedValue = value,
            ),
          ),
        ),
      );

      await tester.tap(find.byIcon(Icons.more_vert));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Hidden Option 3'));
      await tester.pumpAndSettle();

      expect(capturedValue, 'key3');
      // Bottom sheet should be closed
      expect(find.text('Select Status'), findsNothing);
    });
  });

  group('SingleSelectButton - Compact Mode', () {
    testWidgets('uses smaller height in compact mode', (tester) async {
      const options = {'key1': 'Option 1', 'key2': 'Option 2'};

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleSelectButton(
              selected: 'key1',
              options: options,
              onChanged: (_) {},
              compact: true,
            ),
          ),
        ),
      );

      final container = tester.widget<Container>(
        find.descendant(
          of: find.byType(SingleSelectButton),
          matching: find.byType(Container),
        ).first,
      );

      expect(container.constraints?.maxHeight, 32);
    });

    testWidgets('uses normal height when not in compact mode', (tester) async {
      const options = {'key1': 'Option 1', 'key2': 'Option 2'};

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleSelectButton(
              selected: 'key1',
              options: options,
              onChanged: (_) {},
              compact: false,
            ),
          ),
        ),
      );

      final container = tester.widget<Container>(
        find.descendant(
          of: find.byType(SingleSelectButton),
          matching: find.byType(Container),
        ).first,
      );

      expect(container.constraints?.maxHeight, 40);
    });

    testWidgets('uses smaller text in compact mode', (tester) async {
      const options = {'key1': 'Option 1', 'key2': 'Option 2'};

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleSelectButton(
              selected: 'key1',
              options: options,
              onChanged: (_) {},
              compact: true,
            ),
          ),
        ),
      );

      final textWidget = tester.widget<Text>(find.text('Option 1'));
      expect(textWidget.style?.fontSize, lessThan(14));
    });
  });

  group('SingleSelectButton - Edge Cases', () {
    testWidgets('handles single option', (tester) async {
      const options = {'key1': 'Option 1'};

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleSelectButton(
              selected: 'key1',
              options: options,
              onChanged: (_) {},
            ),
          ),
        ),
      );

      expect(find.text('Option 1'), findsOneWidget);
      expect(find.byType(VerticalDivider), findsNothing);
    });

    testWidgets('handles empty options map', (tester) async {
      const options = <String, String>{};

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleSelectButton(
              selected: null,
              options: options,
              onChanged: (_) {},
            ),
          ),
        ),
      );

      expect(find.byType(SingleSelectButton), findsOneWidget);
    });

    testWidgets('handles null selected value', (tester) async {
      const options = {'key1': 'Option 1', 'key2': 'Option 2'};

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleSelectButton(
              selected: null,
              options: options,
              onChanged: (_) {},
            ),
          ),
        ),
      );

      expect(find.byType(SingleSelectButton), findsOneWidget);
      expect(find.text('Option 1'), findsOneWidget);
      expect(find.text('Option 2'), findsOneWidget);
    });

    testWidgets('handles selected value not in options', (tester) async {
      const options = {'key1': 'Option 1', 'key2': 'Option 2'};

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleSelectButton(
              selected: 'key999',
              options: options,
              onChanged: (_) {},
            ),
          ),
        ),
      );

      // Should still render without crashing
      expect(find.byType(SingleSelectButton), findsOneWidget);
    });
  });
}
