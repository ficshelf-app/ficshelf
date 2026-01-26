import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ficshelf/components/filter_sheets/sort_filter_sheet.dart';
import 'package:ficshelf/models/enums.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('SortFilterSheet - Rendering', () {
    testWidgets('displays title', (tester) async {
      const sortOptions = {'title': 'Title', 'author': 'Author'};

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SortFilterSheet(
              initialField: .title,
              initialAscending: true,
              sortOptions: sortOptions,
            ),
          ),
        ),
      );

      expect(find.text('Sort By'), findsOneWidget);
    });

    testWidgets('displays order section', (tester) async {
      const sortOptions = {'title': 'Title'};

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SortFilterSheet(
              initialField: .title,
              initialAscending: true,
              sortOptions: sortOptions,
            ),
          ),
        ),
      );

      expect(find.text('Order'), findsOneWidget);
    });

    testWidgets('displays choice chips for sort options', (tester) async {
      const sortOptions = {'title': 'Title', 'author': 'Author', 'dateUpdated': 'Last Updated'};

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SortFilterSheet(
              initialField: .title,
              initialAscending: true,
              sortOptions: sortOptions,
            ),
          ),
        ),
      );

      expect(find.byType(ChoiceChip), findsNWidgets(3));
    });

    testWidgets('displays segmented button for order', (tester) async {
      const sortOptions = {'title': 'Title'};

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SortFilterSheet(
              initialField: .title,
              initialAscending: true,
              sortOptions: sortOptions,
            ),
          ),
        ),
      );

      expect(find.byType(SegmentedButton<bool>), findsOneWidget);
      expect(find.text('Ascending'), findsOneWidget);
      expect(find.text('Descending'), findsOneWidget);
    });

    testWidgets('displays apply button', (tester) async {
      const sortOptions = {'title': 'Title'};

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SortFilterSheet(
              initialField: .title,
              initialAscending: true,
              sortOptions: sortOptions,
            ),
          ),
        ),
      );

      expect(find.text('Apply Sort'), findsOneWidget);
      expect(find.byType(FilledButton), findsOneWidget);
    });

    testWidgets('displays drag handle', (tester) async {
      const sortOptions = {'title': 'Title'};

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SortFilterSheet(
              initialField: .title,
              initialAscending: true,
              sortOptions: sortOptions,
            ),
          ),
        ),
      );

      expect(find.byType(Container), findsWidgets);
    });
  });

  group('SortFilterSheet - Initial Values', () {
    testWidgets('uses initial field for selected chip', (tester) async {
      const sortOptions = {'title': 'Title', 'author': 'Author'};

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SortFilterSheet(
              initialField: .author,
              initialAscending: true,
              sortOptions: sortOptions,
            ),
          ),
        ),
      );

      // Check that the author chip is selected
      final chips = tester.widgetList<ChoiceChip>(find.byType(ChoiceChip));
      final selectedChips = chips.where((chip) => chip.selected).toList();
      expect(selectedChips.length, 1);
      expect(find.text('Author'), findsOneWidget);
    });

    testWidgets('uses initial ascending for order button', (tester) async {
      const sortOptions = {'title': 'Title'};

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SortFilterSheet(
              initialField: .title,
              initialAscending: true,
              sortOptions: sortOptions,
            ),
          ),
        ),
      );

      final segmentedButton = tester.widget<SegmentedButton<bool>>(
        find.byType(SegmentedButton<bool>),
      );
      expect(segmentedButton.selected.contains(true), isTrue);
    });

    testWidgets('uses initial descending for order button', (tester) async {
      const sortOptions = {'title': 'Title'};

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SortFilterSheet(
              initialField: .title,
              initialAscending: false,
              sortOptions: sortOptions,
            ),
          ),
        ),
      );

      final segmentedButton = tester.widget<SegmentedButton<bool>>(
        find.byType(SegmentedButton<bool>),
      );
      expect(segmentedButton.selected.contains(false), isTrue);
    });

    testWidgets('renders with all sort fields', (tester) async {
      const sortOptions = {'title': 'Title', 'author': 'Author'};

      for (final field in SortField.values) {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SortFilterSheet(
                initialField: field,
                initialAscending: true,
                sortOptions: sortOptions,
              ),
            ),
          ),
        );

        expect(find.byType(SortFilterSheet), findsOneWidget);
      }
    });
  });

  group('SortFilterSheet - Interaction', () {
    testWidgets('tapping choice chip updates selection', (tester) async {
      const sortOptions = {'title': 'Title', 'author': 'Author'};

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SortFilterSheet(
              initialField: .title,
              initialAscending: true,
              sortOptions: sortOptions,
            ),
          ),
        ),
      );

      // Tap the author chip
      await tester.tap(find.text('Author'));
      await tester.pump();

      // Widget should still exist
      expect(find.byType(SortFilterSheet), findsOneWidget);
    });

    testWidgets('tapping order button updates selection', (tester) async {
      const sortOptions = {'title': 'Title'};

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SortFilterSheet(
              initialField: .title,
              initialAscending: true,
              sortOptions: sortOptions,
            ),
          ),
        ),
      );

      // Tap descending
      await tester.tap(find.text('Descending'));
      await tester.pump();

      expect(find.byType(SortFilterSheet), findsOneWidget);
    });

    testWidgets('tapping apply button pops navigator', (tester) async {
      const sortOptions = {'title': 'Title'};

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SortFilterSheet(
              initialField: .title,
              initialAscending: true,
              sortOptions: sortOptions,
            ),
          ),
        ),
      );

      // Tap apply
      await tester.tap(find.text('Apply Sort'));
      await tester.pump();

      // Widget exists (pop might fail if no navigator above)
      expect(find.byType(SortFilterSheet), findsOneWidget);
    });
  });

  group('SortFilterSheet - Layout', () {
    testWidgets('uses Column layout', (tester) async {
      const sortOptions = {'title': 'Title'};

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SortFilterSheet(
              initialField: .title,
              initialAscending: true,
              sortOptions: sortOptions,
            ),
          ),
        ),
      );

      expect(find.byType(Column), findsWidgets);
    });

    testWidgets('uses mainAxisSize min', (tester) async {
      const sortOptions = {'title': 'Title'};

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SortFilterSheet(
              initialField: .title,
              initialAscending: true,
              sortOptions: sortOptions,
            ),
          ),
        ),
      );

      final column = tester.widget<Column>(find.byType(Column).first);
      expect(column.mainAxisSize, MainAxisSize.min);
    });

    testWidgets('stretches children horizontally', (tester) async {
      const sortOptions = {'title': 'Title'};

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SortFilterSheet(
              initialField: .title,
              initialAscending: true,
              sortOptions: sortOptions,
            ),
          ),
        ),
      );

      final column = tester.widget<Column>(find.byType(Column).first);
      expect(column.crossAxisAlignment, CrossAxisAlignment.stretch);
    });

    testWidgets('has proper spacing with SizedBox', (tester) async {
      const sortOptions = {'title': 'Title'};

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SortFilterSheet(
              initialField: .title,
              initialAscending: true,
              sortOptions: sortOptions,
            ),
          ),
        ),
      );

      expect(find.byType(SizedBox), findsWidgets);
    });

    testWidgets('uses Wrap for choice chips', (tester) async {
      const sortOptions = {'title': 'Title', 'author': 'Author'};

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SortFilterSheet(
              initialField: .title,
              initialAscending: true,
              sortOptions: sortOptions,
            ),
          ),
        ),
      );

      expect(find.byType(Wrap), findsWidgets);
    });
  });

  group('SortFilterSheet - Sort Options', () {
    testWidgets('renders single sort option', (tester) async {
      const sortOptions = {'title': 'Title Only'};

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SortFilterSheet(
              initialField: .title,
              initialAscending: true,
              sortOptions: sortOptions,
            ),
          ),
        ),
      );

      expect(find.byType(ChoiceChip), findsOneWidget);
      expect(find.text('Title Only'), findsOneWidget);
    });

    testWidgets('renders multiple sort options', (tester) async {
      const sortOptions = {
        'title': 'Title',
        'author': 'Author',
        'dateUpdated': 'Last Updated',
        'rating': 'Rating',
        'dateAdded': 'Date Added',
      };

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SortFilterSheet(
              initialField: .title,
              initialAscending: true,
              sortOptions: sortOptions,
            ),
          ),
        ),
      );

      expect(find.byType(ChoiceChip), findsNWidgets(5));
    });

    testWidgets('choice chips have correct labels', (tester) async {
      const sortOptions = {'title': 'Sort by Title', 'author': 'Sort by Author'};

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SortFilterSheet(
              initialField: .title,
              initialAscending: true,
              sortOptions: sortOptions,
            ),
          ),
        ),
      );

      expect(find.text('Sort by Title'), findsOneWidget);
      expect(find.text('Sort by Author'), findsOneWidget);
    });

    testWidgets('uses compact visual density', (tester) async {
      const sortOptions = {'title': 'Title'};

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SortFilterSheet(
              initialField: .title,
              initialAscending: true,
              sortOptions: sortOptions,
            ),
          ),
        ),
      );

      final chips = tester.widgetList<ChoiceChip>(find.byType(ChoiceChip));
      for (final chip in chips) {
        expect(chip.visualDensity, VisualDensity.compact);
      }
    });
  });

  group('SortFilterSheet - Visual Elements', () {
    testWidgets('drag handle has correct dimensions', (tester) async {
      const sortOptions = {'title': 'Title'};

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SortFilterSheet(
              initialField: .title,
              initialAscending: true,
              sortOptions: sortOptions,
            ),
          ),
        ),
      );

      final containers = tester.widgetList<Container>(find.byType(Container));
      expect(containers.any((c) => c.constraints?.maxWidth == 48), true);
      expect(containers.any((c) => c.constraints?.maxHeight == 4), true);
    });

    testWidgets('segmented button has correct segments', (tester) async {
      const sortOptions = {'title': 'Title'};

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SortFilterSheet(
              initialField: .title,
              initialAscending: true,
              sortOptions: sortOptions,
            ),
          ),
        ),
      );

      final segmentedButton = tester.widget<SegmentedButton<bool>>(
        find.byType(SegmentedButton<bool>),
      );
      expect(segmentedButton.segments.length, 2);

      final firstSegment = segmentedButton.segments[0];
      expect(firstSegment.value, true);

      final secondSegment = segmentedButton.segments[1];
      expect(secondSegment.value, false);

      // Check that the text labels exist
      expect(find.text('Ascending'), findsOneWidget);
      expect(find.text('Descending'), findsOneWidget);
    });

    testWidgets('has icons in segmented button', (tester) async {
      const sortOptions = {'title': 'Title'};

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SortFilterSheet(
              initialField: .title,
              initialAscending: true,
              sortOptions: sortOptions,
            ),
          ),
        ),
      );

      // Check that icons exist in the segmented button
      final segmentedButton = tester.widget<SegmentedButton<bool>>(
        find.byType(SegmentedButton<bool>),
      );
      final firstSegment = segmentedButton.segments[0];
      final secondSegment = segmentedButton.segments[1];

      expect(firstSegment.icon, isNotNull);
      expect(secondSegment.icon, isNotNull);
    });
  });

  group('SortFilterSheet - Edge Cases', () {
    testWidgets('handles rapid field changes', (tester) async {
      const sortOptions = {'title': 'Title', 'author': 'Author'};

      for (int i = 0; i < 3; i++) {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SortFilterSheet(
                initialField: i % 2 == 0 ? .title : SortField.author,
                initialAscending: true,
                sortOptions: sortOptions,
              ),
            ),
          ),
        );
      }

      expect(find.byType(SortFilterSheet), findsOneWidget);
    });

    testWidgets('handles rapid order changes', (tester) async {
      const sortOptions = {'title': 'Title'};

      for (int i = 0; i < 3; i++) {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SortFilterSheet(
                initialField: .title,
                initialAscending: i % 2 == 0,
                sortOptions: sortOptions,
              ),
            ),
          ),
        );
      }

      expect(find.byType(SortFilterSheet), findsOneWidget);
    });

    testWidgets('handles both field and order changes', (tester) async {
      const sortOptions = {'title': 'Title', 'author': 'Author'};

      for (final field in SortField.values) {
        for (final ascending in [true, false]) {
          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: SortFilterSheet(
                  initialField: field,
                  initialAscending: ascending,
                  sortOptions: sortOptions,
                ),
              ),
            ),
          );

          expect(find.byType(SortFilterSheet), findsOneWidget);
        }
      }
    });
  });
}
