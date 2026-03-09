import 'package:ficshelf/routes/settings/components/shelf_edit_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/test_helpers.dart';

void main() {
  testWidgets('create mode does not show delete action', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: ShelfEditDialog(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.byIcon(Icons.delete_forever_rounded), findsNothing);
    expect(find.text('Create Shelf'), findsOneWidget);
  });

  testWidgets('save returns typed save result', (tester) async {
    ShelfEditDialogResult? result;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) {
              return TextButton(
                onPressed: () async {
                  result = await showDialog<ShelfEditDialogResult>(
                    context: context,
                    builder: (context) => const ShelfEditDialog(),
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
    await tester.ensureVisible(find.byType(TextFormField).first);
    await tester.enterText(find.byType(TextFormField).first, 'Favorites');
    await tester.tap(find.text('Create Shelf'));
    await tester.pumpAndSettle();

    expect(result, isNotNull);
    expect(result!.action, ShelfEditDialogAction.save);
    expect(result!.name, 'Favorites');
  });

  testWidgets('edit mode shows delete action and returns delete result', (tester) async {
    ShelfEditDialogResult? result;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) {
              return TextButton(
                onPressed: () async {
                  result = await showDialog<ShelfEditDialogResult>(
                    context: context,
                    builder: (context) =>
                        ShelfEditDialog(shelf: createTestShelf(name: 'Existing Shelf')),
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

    expect(find.byIcon(Icons.delete_forever_rounded), findsOneWidget);

    await tester.ensureVisible(find.byIcon(Icons.delete_forever_rounded));
    await tester.tap(find.byIcon(Icons.delete_forever_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();

    expect(result, isNotNull);
    expect(result!.action, ShelfEditDialogAction.delete);
  });
}
