import 'package:ficshelf/routes/fics/library/components/sort_filter_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('SortFilterSheet', () {
    testWidgets('should return selected sort options', (tester) async {
      tester.view.physicalSize = const Size(1200, 1200);
      tester.view.devicePixelRatio = 1.0;

      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      Map<String, dynamic>? result;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) {
                return ElevatedButton(
                  onPressed: () async {
                    result = await showModalBottomSheet<Map<String, dynamic>>(
                      context: context,
                      builder: (context) => const SortFilterSheet(
                        initialField: 'added_at',
                        initialAscending: false,
                        sortOptions: {
                          'added_at': 'Added At',
                          'title': 'Title',
                        },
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

      await tester.tap(find.text('Title'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Ascending'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Apply Sort'));
      await tester.pumpAndSettle();

      expect(result, isNotNull);
      expect(result!['sortField'], 'title');
      expect(result!['sortAscending'], true);
    });
  });
}
