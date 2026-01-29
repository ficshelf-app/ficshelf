import 'package:ficshelf/components/forms/tag_list_form_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('TagListFormField', () {
    group('Initial State', () {
      testWidgets('should initialize with provided tags', (tester) async {
        final initialTags = ['adventure', 'action'];

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: TagListFormField(
                initialTags: initialTags,
                labelText: 'Tags',
                helperText: 'Add tags',
                onChanged: (tags) {},
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        // Verify chips are displayed
        expect(find.widgetWithText(Chip, 'adventure'), findsOneWidget);
        expect(find.widgetWithText(Chip, 'action'), findsOneWidget);
      });

      testWidgets('should display initial tags as chips', (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: TagListFormField(
                initialTags: ['romance', 'drama', 'comedy'],
                labelText: 'Tags',
                helperText: 'Add tags',
                onChanged: (tags) {},
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        expect(find.byType(Chip), findsNWidgets(3));
        expect(find.widgetWithText(Chip, 'romance'), findsOneWidget);
        expect(find.widgetWithText(Chip, 'drama'), findsOneWidget);
        expect(find.widgetWithText(Chip, 'comedy'), findsOneWidget);
      });

      testWidgets('should show label text', (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: TagListFormField(
                initialTags: [],
                labelText: 'Genre Tags',
                helperText: 'Add tags',
                onChanged: (tags) {},
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        expect(find.text('Genre Tags'), findsOneWidget);
      });

      testWidgets('should show helper text as hint', (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: TagListFormField(
                initialTags: [],
                labelText: 'Tags',
                helperText: 'Enter genre tags',
                onChanged: (tags) {},
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        expect(find.text('Enter genre tags'), findsOneWidget);
      });

      testWidgets('should handle empty initial tags', (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: TagListFormField(
                initialTags: [],
                labelText: 'Tags',
                helperText: 'Add tags',
                onChanged: (tags) {},
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        // Should not show any chips
        expect(find.byType(Chip), findsNothing);
      });
    });

    group('Adding Tags', () {
      testWidgets('should add tag when typing and pressing Enter', (tester) async {
        List<String> capturedTags = [];

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: TagListFormField(
                initialTags: [],
                labelText: 'Tags',
                helperText: 'Add tags',
                onChanged: (tags) => capturedTags = tags,
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        // Enter text
        await tester.enterText(find.byType(TextField), 'fantasy');
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();

        // Verify tag was added
        expect(capturedTags, ['fantasy']);
        expect(find.widgetWithText(Chip, 'fantasy'), findsOneWidget);

        // Verify input was cleared
        final textField = tester.widget<TextField>(find.byType(TextField));
        expect(textField.controller?.text, '');
      });

      testWidgets('should add tag when typing and clicking add button', (tester) async {
        List<String> capturedTags = [];

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: TagListFormField(
                initialTags: [],
                labelText: 'Tags',
                helperText: 'Add tags',
                onChanged: (tags) => capturedTags = tags,
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        // Enter text
        await tester.enterText(find.byType(TextField), 'sci-fi');

        // Tap add button
        await tester.tap(find.byIcon(Icons.add));
        await tester.pumpAndSettle();

        // Verify tag was added
        expect(capturedTags, ['sci-fi']);
        expect(find.widgetWithText(Chip, 'sci-fi'), findsOneWidget);
      });

      testWidgets('should trim whitespace from tags', (tester) async {
        List<String> capturedTags = [];

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: TagListFormField(
                initialTags: [],
                labelText: 'Tags',
                helperText: 'Add tags',
                onChanged: (tags) => capturedTags = tags,
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        // Enter text with whitespace
        await tester.enterText(find.byType(TextField), '  adventure  ');
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();

        // Verify tag was trimmed
        expect(capturedTags, ['adventure']);
        expect(find.widgetWithText(Chip, 'adventure'), findsOneWidget);
        expect(find.widgetWithText(Chip, '  adventure  '), findsNothing);
      });

      testWidgets('should not add empty tag', (tester) async {
        List<String> capturedTags = [];
        int callCount = 0;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: TagListFormField(
                initialTags: [],
                labelText: 'Tags',
                helperText: 'Add tags',
                onChanged: (tags) {
                  capturedTags = tags;
                  callCount++;
                },
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        // Try to add empty string
        await tester.enterText(find.byType(TextField), '');
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();

        // Try to add only whitespace
        await tester.enterText(find.byType(TextField), '   ');
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();

        // Verify onChanged was not called
        expect(callCount, 0);
        expect(capturedTags, []);
        expect(find.byType(Chip), findsNothing);
      });

      testWidgets('should not add duplicate tags', (tester) async {
        List<String> capturedTags = ['action'];

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: TagListFormField(
                initialTags: ['action'],
                labelText: 'Tags',
                helperText: 'Add tags',
                onChanged: (tags) => capturedTags = tags,
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        // Try to add duplicate tag
        await tester.enterText(find.byType(TextField), 'action');
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();

        // Verify tag was not added again
        expect(capturedTags, ['action']);
        expect(find.widgetWithText(Chip, 'action'), findsOneWidget);
      });

      testWidgets('should call onChanged when tag is added', (tester) async {
        List<String> capturedTags = [];

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: TagListFormField(
                initialTags: [],
                labelText: 'Tags',
                helperText: 'Add tags',
                onChanged: (tags) => capturedTags = tags,
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        // Add first tag
        await tester.enterText(find.byType(TextField), 'first');
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();

        expect(capturedTags, ['first']);

        // Add second tag
        await tester.enterText(find.byType(TextField), 'second');
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();

        expect(capturedTags, ['first', 'second']);
      });

      testWidgets('should clear input after adding tag', (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: TagListFormField(
                initialTags: [],
                labelText: 'Tags',
                helperText: 'Add tags',
                onChanged: (tags) {},
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        // Enter text
        await tester.enterText(find.byType(TextField), 'test tag');
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();

        // Verify input was cleared
        final textField = tester.widget<TextField>(find.byType(TextField));
        expect(textField.controller?.text, '');
      });
    });

    group('Removing Tags', () {
      testWidgets('should remove tag when delete button is tapped', (tester) async {
        List<String> capturedTags = ['first', 'middle', 'last'];

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: TagListFormField(
                initialTags: capturedTags,
                labelText: 'Tags',
                helperText: 'Add tags',
                onChanged: (tags) => capturedTags = tags,
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        // Verify all tags are present
        expect(find.byType(Chip), findsNWidgets(3));

        // Find the delete icon on the middle chip and tap it
        final middleChip = find.widgetWithText(Chip, 'middle');
        final deleteIcon = find.descendant(
          of: middleChip,
          matching: find.byIcon(Icons.close),
        );
        await tester.tap(deleteIcon);
        await tester.pumpAndSettle();

        // Verify tag was removed
        expect(capturedTags, ['first', 'last']);
        expect(find.widgetWithText(Chip, 'middle'), findsNothing);
      });

      testWidgets('should call onChanged when tag is removed', (tester) async {
        List<String> capturedTags = [];
        int callCount = 0;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: TagListFormField(
                initialTags: ['tag1', 'tag2', 'tag3'],
                labelText: 'Tags',
                helperText: 'Add tags',
                onChanged: (tags) {
                  capturedTags = tags;
                  callCount++;
                },
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        // Tap delete button on first chip
        final firstChip = find.byType(Chip).first;
        final deleteIcon = find.descendant(
          of: firstChip,
          matching: find.byIcon(Icons.close),
        );
        await tester.tap(deleteIcon);
        await tester.pumpAndSettle();

        // Verify onChanged was called
        expect(callCount, greaterThan(0));
        expect(capturedTags, isNotEmpty);
      });

      testWidgets('should handle removing last tag', (tester) async {
        List<String> capturedTags = ['only-tag'];

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: TagListFormField(
                initialTags: capturedTags,
                labelText: 'Tags',
                helperText: 'Add tags',
                onChanged: (tags) => capturedTags = tags,
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        // Verify tag is present
        expect(find.byType(Chip), findsOneWidget);

        // Remove the only tag
        final chip = find.byType(Chip).first;
        final deleteIcon = find.descendant(
          of: chip,
          matching: find.byIcon(Icons.close),
        );
        await tester.tap(deleteIcon);
        await tester.pumpAndSettle();

        // Verify tag was removed
        expect(capturedTags, []);
        expect(find.byType(Chip), findsNothing);
      });

      testWidgets('should handle removing middle tag', (tester) async {
        List<String> capturedTags = ['first', 'middle', 'last'];

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: TagListFormField(
                initialTags: capturedTags,
                labelText: 'Tags',
                helperText: 'Add tags',
                onChanged: (tags) => capturedTags = tags,
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        // Remove middle tag
        final middleChip = find.widgetWithText(Chip, 'middle');
        final deleteIcon = find.descendant(
          of: middleChip,
          matching: find.byIcon(Icons.close),
        );
        await tester.tap(deleteIcon);
        await tester.pumpAndSettle();

        // Verify other tags remain in correct order
        expect(capturedTags, ['first', 'last']);
        expect(find.widgetWithText(Chip, 'first'), findsOneWidget);
        expect(find.widgetWithText(Chip, 'last'), findsOneWidget);
      });

      testWidgets('should handle removing first tag', (tester) async {
        List<String> capturedTags = ['first', 'second', 'third'];

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: TagListFormField(
                initialTags: capturedTags,
                labelText: 'Tags',
                helperText: 'Add tags',
                onChanged: (tags) => capturedTags = tags,
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        // Remove first tag
        final firstChip = find.widgetWithText(Chip, 'first');
        final deleteIcon = find.descendant(
          of: firstChip,
          matching: find.byIcon(Icons.close),
        );
        await tester.tap(deleteIcon);
        await tester.pumpAndSettle();

        // Verify remaining tags
        expect(capturedTags, ['second', 'third']);
        expect(find.widgetWithText(Chip, 'second'), findsOneWidget);
        expect(find.widgetWithText(Chip, 'third'), findsOneWidget);
      });
    });

    group('Edge Cases', () {
      testWidgets('should handle tags with special characters', (tester) async {
        List<String> capturedTags = [];

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: TagListFormField(
                initialTags: [],
                labelText: 'Tags',
                helperText: 'Add tags',
                onChanged: (tags) => capturedTags = tags,
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        // Add tag with special characters
        await tester.enterText(find.byType(TextField), 'sci-fi/fantasy');
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();

        expect(capturedTags, ['sci-fi/fantasy']);
        expect(find.widgetWithText(Chip, 'sci-fi/fantasy'), findsOneWidget);
      });

      testWidgets('should handle very long tag names', (tester) async {
        final longTag = 'a' * 100;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: TagListFormField(
                initialTags: [longTag],
                labelText: 'Tags',
                helperText: 'Add tags',
                onChanged: (tags) {},
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        // Should still display the chip
        expect(find.byType(Chip), findsOneWidget);
        expect(find.widgetWithText(Chip, longTag), findsOneWidget);
      });

      testWidgets('should handle many tags', (tester) async {
        final manyTags = List.generate(20, (i) => 'tag$i');

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: TagListFormField(
                initialTags: manyTags,
                labelText: 'Tags',
                helperText: 'Add tags',
                onChanged: (tags) {},
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        // Should display all chips
        expect(find.byType(Chip), findsNWidgets(20));
      });

      testWidgets('should update when initialTags changes', (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: TagListFormField(
                initialTags: ['tag1'],
                labelText: 'Tags',
                helperText: 'Add tags',
                onChanged: (tags) => {},
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        expect(find.byType(Chip), findsOneWidget);

        // Update with new initial tags
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: TagListFormField(
                initialTags: ['tag1', 'tag2', 'tag3'],
                labelText: 'Tags',
                helperText: 'Add tags',
                onChanged: (tags) => {},
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        // Should show updated tags
        expect(find.byType(Chip), findsNWidgets(3));
        expect(find.widgetWithText(Chip, 'tag1'), findsOneWidget);
        expect(find.widgetWithText(Chip, 'tag2'), findsOneWidget);
        expect(find.widgetWithText(Chip, 'tag3'), findsOneWidget);
      });

      testWidgets('should not call onChanged when add button tapped with empty input', (tester) async {
        int callCount = 0;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: TagListFormField(
                initialTags: [],
                labelText: 'Tags',
                helperText: 'Add tags',
                onChanged: (tags) => callCount++,
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        // Tap add button without entering text
        await tester.tap(find.byIcon(Icons.add));
        await tester.pumpAndSettle();

        // Verify onChanged was not called
        expect(callCount, 0);
      });

      testWidgets('should handle rapid tag additions', (tester) async {
        List<String> capturedTags = [];

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: TagListFormField(
                initialTags: [],
                labelText: 'Tags',
                helperText: 'Add tags',
                onChanged: (tags) => capturedTags = tags,
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        // Rapidly add multiple tags
        for (int i = 1; i <= 5; i++) {
          await tester.enterText(find.byType(TextField), 'tag$i');
          await tester.testTextInput.receiveAction(TextInputAction.done);
          await tester.pump();
        }

        await tester.pumpAndSettle();

        // Verify all tags were added
        expect(capturedTags.length, 5);
        expect(find.byType(Chip), findsNWidgets(5));
      });
    });

    group('Integration', () {
      testWidgets('should handle adding and removing tags in sequence', (tester) async {
        List<String> capturedTags = [];

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: TagListFormField(
                initialTags: ['initial'],
                labelText: 'Tags',
                helperText: 'Add tags',
                onChanged: (tags) => capturedTags = tags,
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        // Add a tag
        await tester.enterText(find.byType(TextField), 'new-tag');
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();

        expect(capturedTags, ['initial', 'new-tag']);

        // Remove the initial tag
        final initialChip = find.widgetWithText(Chip, 'initial');
        final deleteIcon = find.descendant(
          of: initialChip,
          matching: find.byIcon(Icons.close),
        );
        await tester.tap(deleteIcon);
        await tester.pumpAndSettle();

        expect(capturedTags, ['new-tag']);

        // Add another tag
        await tester.enterText(find.byType(TextField), 'another-tag');
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();

        expect(capturedTags, ['new-tag', 'another-tag']);
      });

      testWidgets('should maintain state across multiple operations', (tester) async {
        List<String> capturedTags = [];

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: TagListFormField(
                initialTags: [],
                labelText: 'Tags',
                helperText: 'Add tags',
                onChanged: (tags) => capturedTags = tags,
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        // Add three tags
        await tester.enterText(find.byType(TextField), 'tag1');
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pump();

        await tester.enterText(find.byType(TextField), 'tag2');
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pump();

        await tester.enterText(find.byType(TextField), 'tag3');
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();

        expect(capturedTags, ['tag1', 'tag2', 'tag3']);

        // Remove middle tag
        final tag2Chip = find.widgetWithText(Chip, 'tag2');
        final tag2DeleteIcon = find.descendant(
          of: tag2Chip,
          matching: find.byIcon(Icons.close),
        );
        await tester.tap(tag2DeleteIcon);
        await tester.pumpAndSettle();

        expect(capturedTags, ['tag1', 'tag3']);

        // Try to add duplicate
        await tester.enterText(find.byType(TextField), 'tag1');
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();

        // Should still have tag1 and tag3
        expect(capturedTags, ['tag1', 'tag3']);
        expect(find.byType(Chip), findsNWidgets(2));
      });
    });
  });
}
