import 'package:ficshelf/models/read_status.dart';
import 'package:ficshelf/routes/fics/library/components/unified_filter_sheet.dart';
import 'package:ficshelf/routes/fics/library/models/filter_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('UnifiedFilterSheet', () {
    testWidgets('should update state when selecting options', (tester) async {
      // Increase screen size
      tester.view.physicalSize = const Size(1600, 1600);
      tester.view.devicePixelRatio = 1.0;

      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      FilterState? returnedState;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) {
                return ElevatedButton(
                  onPressed: () async {
                    returnedState = await showModalBottomSheet<FilterState>(
                      context: context,
                      isScrollControlled: true,
                      builder: (context) => const UnifiedFilterSheet(initialState: FilterState()),
                    );
                  },
                  child: const Text('Open'),
                );
              },
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      // Select Read Status: Finished
      await tester.tap(find.text('Finished'));
      await tester.pumpAndSettle();

      // Select Word Count: 50k+
      await tester.tap(find.text('50k+'));
      await tester.pumpAndSettle();

      // Select Rating: 4 stars (index 3 of StarRatingFormField stars)
      await tester.tap(find.byIcon(Icons.star_border).at(3)); // 4th star
      await tester.pumpAndSettle();

      // Apply
      await tester.tap(find.text('Apply Filters'));
      await tester.pumpAndSettle();

      expect(returnedState, isNotNull);
      expect(returnedState!.readStatus, ReadStatus.finished);
      expect(returnedState!.wordsMin, 50000);
      expect(returnedState!.wordsMax, isNull);
      expect(returnedState!.ratingMin, 8); // 4 stars = 8 value in our system
    });

    testWidgets('Clear All should reset the state', (tester) async {
      tester.view.physicalSize = const Size(1600, 1600);
      tester.view.devicePixelRatio = 1.0;

      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      FilterState? returnedState;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) {
                return ElevatedButton(
                  onPressed: () async {
                    returnedState = await showModalBottomSheet<FilterState>(
                      context: context,
                      isScrollControlled: true,
                      builder: (context) => const UnifiedFilterSheet(
                        initialState: FilterState(readStatus: .reading, ratingMin: 10),
                      ),
                    );
                  },
                  child: const Text('Open'),
                );
              },
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      expect(find.text('Clear All'), findsOneWidget);
      await tester.tap(find.text('Clear All'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Apply Filters'));
      await tester.pumpAndSettle();

      expect(returnedState, const FilterState());
    });
  });
}
