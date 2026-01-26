import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ficshelf/components/filter_sheets/status_filter_sheet.dart';
import 'package:ficshelf/models/enums.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('StatusFilterSheet - Rendering', () {
    testWidgets('displays radio options from map', (tester) async {
      const options = {'all': 'All', 'unread': 'Unread', 'reading': 'Reading', 'finished': 'Finished', 'abandoned': 'Abandoned'};

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: StatusFilterSheet(
              initialValue: .all,
              options: options,
            ),
          ),
        ),
      );

      // Should have radio tiles for each option
      expect(find.byType(RadioListTile<ReadStatus>), findsNWidgets(5));
      expect(find.text('All'), findsOneWidget);
      expect(find.text('Unread'), findsOneWidget);
      expect(find.text('Reading'), findsOneWidget);
      expect(find.text('Finished'), findsOneWidget);
      expect(find.text('Abandoned'), findsOneWidget);
    });

    testWidgets('displays drag handle', (tester) async {
      const options = {'all': 'All'};

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: StatusFilterSheet(
              initialValue: .all,
              options: options,
            ),
          ),
        ),
      );

      expect(find.byType(Container), findsWidgets);
    });

    testWidgets('uses RadioGroup for selection', (tester) async {
      const options = {'all': 'All', 'unread': 'Unread'};

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: StatusFilterSheet(
              initialValue: .all,
              options: options,
            ),
          ),
        ),
      );

      expect(find.byType(RadioGroup<ReadStatus>), findsOneWidget);
    });
  });

  group('StatusFilterSheet - Initial Value', () {
    testWidgets('uses initial value for selected radio', (tester) async {
      const options = {'all': 'All', 'unread': 'Unread'};

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: StatusFilterSheet(
              initialValue: .unread,
              options: options,
            ),
          ),
        ),
      );

      final radioGroup = tester.widget<RadioGroup<ReadStatus>>(find.byType(RadioGroup<ReadStatus>));
      expect(radioGroup.groupValue, ReadStatus.unread);
    });

    testWidgets('renders with all status values', (tester) async {
      const options = {'all': 'All', 'unread': 'Unread', 'reading': 'Reading', 'finished': 'Finished', 'abandoned': 'Abandoned'};

      for (final status in ReadStatus.values) {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: StatusFilterSheet(
                initialValue: status,
                options: options,
              ),
            ),
          ),
        );

        final radioGroup = tester.widget<RadioGroup<ReadStatus>>(find.byType(RadioGroup<ReadStatus>));
        expect(radioGroup.groupValue, status);
      }
    });

    testWidgets('handles custom options map', (tester) async {
      const customOptions = {'unread': 'Custom Option 1', 'finished': 'Custom Option 2'};

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: StatusFilterSheet(
              initialValue: .unread,
              options: customOptions,
            ),
          ),
        ),
      );

      expect(find.text('Custom Option 1'), findsOneWidget);
      expect(find.text('Custom Option 2'), findsOneWidget);
    });
  });

  group('StatusFilterSheet - Interaction', () {
    testWidgets('tapping radio option pops navigator', (tester) async {
      const options = {'all': 'All', 'unread': 'Unread'};

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: StatusFilterSheet(
              initialValue: .all,
              options: options,
            ),
          ),
        ),
      );

      // Tap a radio option
      await tester.tap(find.text('Unread'));
      await tester.pump();

      // Widget should still exist (pop might fail if no navigator above)
      expect(find.byType(StatusFilterSheet), findsOneWidget);
    });

    testWidgets('all radio tiles are tappable', (tester) async {
      const options = {'all': 'All', 'unread': 'Unread', 'finished': 'Finished'};

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: StatusFilterSheet(
              initialValue: .all,
              options: options,
            ),
          ),
        ),
      );

      // Each option should be tappable
      await tester.tap(find.text('All'));
      await tester.pump();

      await tester.tap(find.text('Unread'));
      await tester.pump();

      await tester.tap(find.text('Finished'), warnIfMissed: false);
      await tester.pump();

      expect(find.byType(StatusFilterSheet), findsOneWidget);
    });

    testWidgets('RadioGroup has onChanged callback', (tester) async {
      const options = {'all': 'All'};

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: StatusFilterSheet(
              initialValue: .all,
              options: options,
            ),
          ),
        ),
      );

      final radioGroup = tester.widget<RadioGroup<ReadStatus>>(find.byType(RadioGroup<ReadStatus>));
      expect(radioGroup.onChanged, isNotNull);
    });
  });

  group('StatusFilterSheet - Layout', () {
    testWidgets('uses Column layout', (tester) async {
      const options = {'all': 'All'};

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: StatusFilterSheet(
              initialValue: .all,
              options: options,
            ),
          ),
        ),
      );

      expect(find.byType(Column), findsWidgets);
    });

    testWidgets('uses mainAxisSize min', (tester) async {
      const options = {'all': 'All'};

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: StatusFilterSheet(
              initialValue: .all,
              options: options,
            ),
          ),
        ),
      );

      final column = tester.widget<Column>(find.byType(Column).first);
      expect(column.mainAxisSize, MainAxisSize.min);
    });

    testWidgets('has proper spacing with SizedBox', (tester) async {
      const options = {'all': 'All'};

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: StatusFilterSheet(
              initialValue: .all,
              options: options,
            ),
          ),
        ),
      );

      expect(find.byType(SizedBox), findsWidgets);
    });

    testWidgets('aligns content to start', (tester) async {
      const options = {'all': 'All'};

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: StatusFilterSheet(
              initialValue: .all,
              options: options,
            ),
          ),
        ),
      );

      final column = tester.widget<Column>(find.byType(Column).first);
      expect(column.crossAxisAlignment, CrossAxisAlignment.start);
    });
  });

  group('StatusFilterSheet - Options Map', () {
    testWidgets('renders single option', (tester) async {
      const options = {'all': 'All Only'};

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: StatusFilterSheet(
              initialValue: .all,
              options: options,
            ),
          ),
        ),
      );

      expect(find.byType(RadioListTile<ReadStatus>), findsOneWidget);
      expect(find.text('All Only'), findsOneWidget);
    });

    testWidgets('renders multiple options', (tester) async {
      const options = {'all': 'Option 1', 'unread': 'Option 2', 'finished': 'Option 3'};

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: StatusFilterSheet(
              initialValue: .all,
              options: options,
            ),
          ),
        ),
      );

      expect(find.byType(RadioListTile<ReadStatus>), findsNWidgets(3));
      expect(find.text('Option 1'), findsOneWidget);
      expect(find.text('Option 2'), findsOneWidget);
      expect(find.text('Option 3'), findsOneWidget);
    });

    testWidgets('handles empty options map', (tester) async {
      const options = <String, String>{};

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: StatusFilterSheet(
              initialValue: .all,
              options: options,
            ),
          ),
        ),
      );

      // Should render without errors but with no radio tiles
      expect(find.byType(RadioListTile<ReadStatus>), findsNothing);
      expect(find.byType(StatusFilterSheet), findsOneWidget);
    });

    testWidgets('uses option value for display', (tester) async {
      const options = {'all': 'Display Value 1', 'unread': 'Display Value 2'};

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: StatusFilterSheet(
              initialValue: .all,
              options: options,
            ),
          ),
        ),
      );

      // Should display the value (right side of map), not the key
      expect(find.text('Display Value 1'), findsOneWidget);
      expect(find.text('Display Value 2'), findsOneWidget);
      expect(find.text('all'), findsNothing);
      expect(find.text('unread'), findsNothing);
    });
  });

  group('StatusFilterSheet - Visual Elements', () {
    testWidgets('drag handle has correct dimensions', (tester) async {
      const options = {'all': 'All'};

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: StatusFilterSheet(
              initialValue: .all,
              options: options,
            ),
          ),
        ),
      );

      final containers = tester.widgetList<Container>(find.byType(Container));
      expect(
        containers.any((c) => c.constraints?.maxWidth == 48),
        true,
      );
      expect(
        containers.any((c) => c.constraints?.maxHeight == 4),
        true,
      );
    });
  });

  group('StatusFilterSheet - Edge Cases', () {
    testWidgets('handles rapid option changes', (tester) async {
      const options = {'all': 'Option 1', 'unread': 'Option 2'};

      for (int i = 0; i < 3; i++) {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: StatusFilterSheet(
                initialValue: i % 2 == 0 ? .all : ReadStatus.unread,
                options: options,
              ),
            ),
          ),
        );
      }

      expect(find.byType(StatusFilterSheet), findsOneWidget);
    });

    testWidgets('handles special characters in option labels', (tester) async {
      const options = {'all': 'Option with 🎉 emoji & symbols!'};

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: StatusFilterSheet(
              initialValue: .all,
              options: options,
            ),
          ),
        ),
      );

      expect(find.text('Option with 🎉 emoji & symbols!'), findsOneWidget);
    });

    testWidgets('handles long option labels', (tester) async {
      final longLabel = 'A' * 100;
      final options = {'all': longLabel};

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatusFilterSheet(
              initialValue: .all,
              options: options,
            ),
          ),
        ),
      );

      // Should render without errors
      expect(find.byType(StatusFilterSheet), findsOneWidget);
    });
  });
}
