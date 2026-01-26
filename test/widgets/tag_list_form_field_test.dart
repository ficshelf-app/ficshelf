import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ficshelf/components/forms/tag_list_form_field.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('TagListFormField - Functionality', () {
    testWidgets('adds tag when entering text and pressing enter', (tester) async {
      List<String> capturedTags = [];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TagListFormField(
              initialTags: const [],
              labelText: 'Tags',
              helperText: 'Add tags',
              onChanged: (tags) => capturedTags = tags,
            ),
          ),
        ),
      );

      // Enter text and submit
      await tester.enterText(find.byType(TextFormField), 'fantasy');
      await tester.testTextInput.receiveAction(.done);
      await tester.pump();

      expect(capturedTags, contains('fantasy'));
      expect(find.text('fantasy'), findsOneWidget);
    });

    testWidgets('adds tag when clicking add button', (tester) async {
      List<String> capturedTags = [];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TagListFormField(
              initialTags: const [],
              labelText: 'Tags',
              helperText: 'Add tags',
              onChanged: (tags) => capturedTags = tags,
            ),
          ),
        ),
      );

      // Enter text and click add button
      await tester.enterText(find.byType(TextFormField), 'romance');
      await tester.tap(find.byIcon(Icons.add));
      await tester.pump();

      expect(capturedTags, contains('romance'));
      expect(find.text('romance'), findsOneWidget);
    });

    testWidgets('removes tag when clicking delete on chip', (tester) async {
      List<String> capturedTags = ['fantasy', 'romance'];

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

      await tester.pump();

      // Both tags should be visible
      expect(find.text('fantasy'), findsOneWidget);
      expect(find.text('romance'), findsOneWidget);

      // Tap delete icon on romance chip
      await tester.tap(find.descendant(
        of: find.ancestor(
          of: find.text('romance'),
          matching: find.byType(Chip),
        ),
        matching: find.byIcon(Icons.close),
      ));
      await tester.pump();

      // Only fantasy should remain
      expect(find.text('fantasy'), findsOneWidget);
      expect(find.text('romance'), findsNothing);
      expect(capturedTags, ['fantasy']);
    });

    testWidgets('clears input after adding tag', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TagListFormField(
              initialTags: const [],
              labelText: 'Tags',
              helperText: 'Add tags',
              onChanged: (tags) => {},
            ),
          ),
        ),
      );

      // Add tag
      await tester.enterText(find.byType(TextFormField), 'adventure');
      await tester.tap(find.byIcon(Icons.add));
      await tester.pump();

      // Input field should be cleared
      final textField = tester.widget<TextFormField>(find.byType(TextFormField));
      expect(textField.controller!.text, '');
    });

    testWidgets('does not add empty tag', (tester) async {
      List<String> capturedTags = [];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TagListFormField(
              initialTags: const [],
              labelText: 'Tags',
              helperText: 'Add tags',
              onChanged: (tags) => capturedTags = tags,
            ),
          ),
        ),
      );

      // Try to add empty tag
      await tester.enterText(find.byType(TextFormField), '');
      await tester.tap(find.byIcon(Icons.add));
      await tester.pump();

      expect(capturedTags, isEmpty);
      expect(find.byType(Chip), findsNothing);
    });

    testWidgets('does not add whitespace-only tag', (tester) async {
      List<String> capturedTags = [];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TagListFormField(
              initialTags: const [],
              labelText: 'Tags',
              helperText: 'Add tags',
              onChanged: (tags) => capturedTags = tags,
            ),
          ),
        ),
      );

      // Try to add whitespace tag
      await tester.enterText(find.byType(TextFormField), '   ');
      await tester.tap(find.byIcon(Icons.add));
      await tester.pump();

      expect(capturedTags, isEmpty);
      expect(find.byType(Chip), findsNothing);
    });

    testWidgets('trims whitespace from tags', (tester) async {
      List<String> capturedTags = [];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TagListFormField(
              initialTags: const [],
              labelText: 'Tags',
              helperText: 'Add tags',
              onChanged: (tags) => capturedTags = tags,
            ),
          ),
        ),
      );

      // Add tag with whitespace
      await tester.enterText(find.byType(TextFormField), '  sci-fi  ');
      await tester.tap(find.byIcon(Icons.add));
      await tester.pump();

      expect(capturedTags, ['sci-fi']);
      expect(find.text('sci-fi'), findsOneWidget);
    });

    testWidgets('prevents duplicate tags', (tester) async {
      List<String> capturedTags = ['fantasy'];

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

      await tester.pump();

      // Try to add duplicate tag
      await tester.enterText(find.byType(TextFormField), 'fantasy');
      await tester.tap(find.byIcon(Icons.add));
      await tester.pump();

      // Should only have one fantasy tag
      expect(capturedTags.length, 1);
      expect(capturedTags, ['fantasy']);

      // Should only see one chip
      expect(find.byType(Chip), findsOneWidget);
    });

    testWidgets('displays initial tags correctly on load', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TagListFormField(
              initialTags: const ['tag1', 'tag2'],
              labelText: 'Tags',
              helperText: 'Add tags',
              onChanged: (tags) {},
            ),
          ),
        ),
      );

      await tester.pump();

      // Initial tags should be displayed
      expect(find.text('tag1'), findsOneWidget);
      expect(find.text('tag2'), findsOneWidget);
      expect(find.byType(Chip), findsNWidgets(2));
    });

    testWidgets('adds multiple tags sequentially', (tester) async {
      List<String> capturedTags = [];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TagListFormField(
              initialTags: const [],
              labelText: 'Tags',
              helperText: 'Add tags',
              onChanged: (tags) => capturedTags = tags,
            ),
          ),
        ),
      );

      // Add first tag
      await tester.enterText(find.byType(TextFormField), 'fantasy');
      await tester.tap(find.byIcon(Icons.add));
      await tester.pump();

      expect(capturedTags, ['fantasy']);

      // Add second tag
      await tester.enterText(find.byType(TextFormField), 'romance');
      await tester.tap(find.byIcon(Icons.add));
      await tester.pump();

      expect(capturedTags, ['fantasy', 'romance']);
      expect(find.byType(Chip), findsNWidgets(2));
    });

    testWidgets('displays initial tags as chips', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TagListFormField(
              initialTags: ['fantasy', 'romance', 'scifi'],
              labelText: 'Tags',
              helperText: 'Add tags',
              onChanged: (tags) {},
            ),
          ),
        ),
      );

      await tester.pump();

      expect(find.byType(Chip), findsNWidgets(3));
      expect(find.text('fantasy'), findsOneWidget);
      expect(find.text('romance'), findsOneWidget);
      expect(find.text('scifi'), findsOneWidget);
    });

    testWidgets('does not show chips when no tags', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TagListFormField(
              initialTags: const [],
              labelText: 'Tags',
              helperText: 'Add tags',
              onChanged: (tags) {},
            ),
          ),
        ),
      );

      await tester.pump();

      expect(find.byType(Chip), findsNothing);
    });

    testWidgets('shows label and helper text', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TagListFormField(
              initialTags: const [],
              labelText: 'Genre Tags',
              helperText: 'Enter genre tags',
              onChanged: (tags) {},
            ),
          ),
        ),
      );

      expect(find.text('Genre Tags'), findsOneWidget);
      expect(find.text('Enter genre tags'), findsOneWidget);
    });
  });

  group('TagListFormField - Edge Cases', () {
    testWidgets('handles special characters in tags', (tester) async {
      List<String> capturedTags = [];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TagListFormField(
              initialTags: const [],
              labelText: 'Tags',
              helperText: 'Add tags',
              onChanged: (tags) => capturedTags = tags,
            ),
          ),
        ),
      );

      // Add tag with special characters
      await tester.enterText(find.byType(TextFormField), 'sci-fi & fantasy');
      await tester.tap(find.byIcon(Icons.add));
      await tester.pump();

      expect(capturedTags, ['sci-fi & fantasy']);
      expect(find.text('sci-fi & fantasy'), findsOneWidget);
    });

    testWidgets('handles long tag names', (tester) async {
      List<String> capturedTags = [];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TagListFormField(
              initialTags: const [],
              labelText: 'Tags',
              helperText: 'Add tags',
              onChanged: (tags) => capturedTags = tags,
            ),
          ),
        ),
      );

      // Add very long tag
      final longTag = 'a' * 100;
      await tester.enterText(find.byType(TextFormField), longTag);
      await tester.tap(find.byIcon(Icons.add));
      await tester.pump();

      expect(capturedTags, [longTag]);
      expect(find.byType(Chip), findsOneWidget);
    });

    testWidgets('removes correct tag when multiple similar tags exist', (tester) async {
      List<String> capturedTags = ['tag', 'tag1', 'tag2'];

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

      await tester.pump();

      // Remove tag1
      await tester.tap(find.descendant(
        of: find.ancestor(
          of: find.text('tag1'),
          matching: find.byType(Chip),
        ),
        matching: find.byIcon(Icons.close),
      ));
      await tester.pump();

      expect(capturedTags, ['tag', 'tag2']);
      expect(find.text('tag'), findsOneWidget);
      expect(find.text('tag1'), findsNothing);
      expect(find.text('tag2'), findsOneWidget);
    });

    testWidgets('handles rapid add and remove operations', (tester) async {
      List<String> capturedTags = [];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TagListFormField(
              initialTags: const [],
              labelText: 'Tags',
              helperText: 'Add tags',
              onChanged: (tags) => capturedTags = tags,
            ),
          ),
        ),
      );

      // Add and remove multiple times
      for (int i = 0; i < 3; i++) {
        await tester.enterText(find.byType(TextFormField), 'tag$i');
        await tester.tap(find.byIcon(Icons.add));
        await tester.pump();
      }

      expect(capturedTags, ['tag0', 'tag1', 'tag2']);

      // Remove all tags - tap delete icons
      await tester.tap(find.descendant(
        of: find.ancestor(
          of: find.text('tag0'),
          matching: find.byType(Chip),
        ),
        matching: find.byIcon(Icons.close),
      ));
      await tester.pump();

      await tester.tap(find.descendant(
        of: find.ancestor(
          of: find.text('tag1'),
          matching: find.byType(Chip),
        ),
        matching: find.byIcon(Icons.close),
      ));
      await tester.pump();

      await tester.tap(find.descendant(
        of: find.ancestor(
          of: find.text('tag2'),
          matching: find.byType(Chip),
        ),
        matching: find.byIcon(Icons.close),
      ));
      await tester.pump();

      expect(capturedTags, isEmpty);
    });

    testWidgets('displays different initial tags correctly', (tester) async {
      // First widget with tag1
      await tester.pumpWidget(
        MaterialApp(
          key: const ValueKey('widget1'),
          home: Scaffold(
            body: TagListFormField(
              initialTags: const ['tag1'],
              labelText: 'Tags',
              helperText: 'Add tags',
              onChanged: (tags) {},
            ),
          ),
        ),
      );

      await tester.pump();

      expect(find.text('tag1'), findsOneWidget);

      // Second widget with tag2 and tag3
      await tester.pumpWidget(
        MaterialApp(
          key: const ValueKey('widget2'),
          home: Scaffold(
            body: TagListFormField(
              initialTags: const ['tag2', 'tag3'],
              labelText: 'Tags',
              helperText: 'Add tags',
              onChanged: (tags) {},
            ),
          ),
        ),
      );

      await tester.pump();

      expect(find.text('tag1'), findsNothing);
      expect(find.text('tag2'), findsOneWidget);
      expect(find.text('tag3'), findsOneWidget);
    });
  });

  group('TagListFormField - Chip Behavior', () {
    testWidgets('chips have delete icon', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TagListFormField(
              initialTags: ['fantasy'],
              labelText: 'Tags',
              helperText: 'Add tags',
              onChanged: (tags) {},
            ),
          ),
        ),
      );

      final chip = tester.widget<Chip>(find.byType(Chip));
      expect(chip.deleteIcon, isNotNull);
      expect(chip.onDeleted, isNotNull);
    });

    testWidgets('chips use compact visual density', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TagListFormField(
              initialTags: ['fantasy'],
              labelText: 'Tags',
              helperText: 'Add tags',
              onChanged: (tags) {},
            ),
          ),
        ),
      );

      final chip = tester.widget<Chip>(find.byType(Chip));
      expect(chip.visualDensity, VisualDensity.compact);
    });

    testWidgets('all chips are wrapped in Wrap widget', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TagListFormField(
              initialTags: ['tag1', 'tag2', 'tag3', 'tag4', 'tag5'],
              labelText: 'Tags',
              helperText: 'Add tags',
              onChanged: (tags) {},
            ),
          ),
        ),
      );

      expect(find.byType(Wrap), findsOneWidget);
      expect(find.byType(Chip), findsNWidgets(5));
    });
  });
}
