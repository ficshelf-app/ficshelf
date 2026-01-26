import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ficshelf/components/forms/star_rating_input.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('StarRatingInput - Rendering', () {
    testWidgets('displays 5 stars', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: StarRatingInput(value: 5),
          ),
        ),
      );

      expect(find.byIcon(Icons.star), findsWidgets);
      expect(find.byType(StarRatingInput), findsOneWidget);
    });

    testWidgets('shows all border stars when value is 0', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: StarRatingInput(value: 0),
          ),
        ),
      );

      // All 5 stars should be border (grey)
      expect(find.byIcon(Icons.star_border), findsWidgets);
      expect(find.byIcon(Icons.star), findsNothing);
      expect(find.byIcon(Icons.star_half), findsNothing);
    });

    testWidgets('shows all filled stars when value is 10', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: StarRatingInput(value: 10),
          ),
        ),
      );

      // All 5 stars should be filled
      expect(find.byIcon(Icons.star), findsWidgets);
      expect(find.byIcon(Icons.star_border), findsNothing);
      expect(find.byIcon(Icons.star_half), findsNothing);
    });

    testWidgets('shows mixed stars for value 5', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: StarRatingInput(value: 5),
          ),
        ),
      );

      // 2.5 stars = 2 filled, 1 half, 2 border
      expect(find.byIcon(Icons.star), findsWidgets);
      expect(find.byIcon(Icons.star_half), findsOneWidget);
    });

    testWidgets('shows half star correctly', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: StarRatingInput(value: 7),
          ),
        ),
      );

      // 3.5 stars = 3 filled, 1 half, 1 border
      expect(find.byIcon(Icons.star), findsWidgets);
      expect(find.byIcon(Icons.star_half), findsOneWidget);
      expect(find.byIcon(Icons.star_border), findsWidgets);
    });

    testWidgets('shows correct icons for value 1', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: StarRatingInput(value: 1),
          ),
        ),
      );

      // 0.5 stars = 1 half, 4 border
      expect(find.byIcon(Icons.star_half), findsOneWidget);
      expect(find.byIcon(Icons.star_border), findsWidgets);
      expect(find.byIcon(Icons.star), findsNothing);
    });

    testWidgets('shows correct icons for value 2', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: StarRatingInput(value: 2),
          ),
        ),
      );

      // 1 star = 1 filled, 4 border
      expect(find.byIcon(Icons.star), findsOneWidget);
      expect(find.byIcon(Icons.star_border), findsWidgets);
      expect(find.byIcon(Icons.star_half), findsNothing);
    });

    testWidgets('uses custom size', (tester) async {
      const customSize = 48.0;

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: StarRatingInput(
              value: 5,
              size: customSize,
            ),
          ),
        ),
      );

      final icon = tester.widget<Icon>(find.byType(Icon).first);
      expect(icon.size, customSize);
    });

    testWidgets('uses custom color', (tester) async {
      const customColor = Colors.red;

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: StarRatingInput(
              value: 5,
              color: customColor,
            ),
          ),
        ),
      );

      final icon = tester.widget<Icon>(find.byType(Icon).first);
      expect(icon.color, customColor);
    });

    testWidgets('uses amber color by default when value > 0', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: StarRatingInput(value: 5),
          ),
        ),
      );

      final icon = tester.widget<Icon>(find.byType(Icon).first);
      expect(icon.color, Colors.amber);
    });

    testWidgets('uses grey color when value is 0', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: StarRatingInput(value: 0),
          ),
        ),
      );

      final icon = tester.widget<Icon>(find.byType(Icon).first);
      expect(icon.color, Colors.grey);
    });
  });

  group('StarRatingInput - Read-only Mode', () {
    testWidgets('does not wrap in GestureDetector when onChanged is null', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: StarRatingInput(value: 5),
          ),
        ),
      );

      expect(find.byType(GestureDetector), findsNothing);
      expect(find.byType(StarRatingInput), findsOneWidget);
    });

    testWidgets('shows stars correctly in read-only mode', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: StarRatingInput(value: 6),
          ),
        ),
      );

      // Should show 3 filled stars, 2 border stars
      expect(find.byIcon(Icons.star), findsWidgets);
      expect(find.byIcon(Icons.star_border), findsWidgets);
    });
  });

  group('StarRatingInput - Interaction', () {
    testWidgets('wraps stars in GestureDetector when onChanged provided', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StarRatingInput(
              value: 0,
              onChanged: (value) {},
            ),
          ),
        ),
      );

      expect(find.byType(GestureDetector), findsWidgets);
    });

    testWidgets('tapping first star triggers callback', (tester) async {
      int? selectedValue;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StarRatingInput(
              value: 0,
              onChanged: (value) => selectedValue = value,
            ),
          ),
        ),
      );

      // Tap first star
      await tester.tap(find.byType(StarRatingInput));
      await tester.pump();

      // Callback should be triggered with some value
      expect(selectedValue, isNotNull);
      expect(selectedValue! >= 0 && selectedValue! <= 10, true);
    });


    testWidgets('callback is invoked on tap', (tester) async {
      int callbackCount = 0;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StarRatingInput(
              value: 0,
              onChanged: (value) => callbackCount++,
            ),
          ),
        ),
      );

      expect(callbackCount, 0);

      // Tap the widget
      await tester.tap(find.byType(StarRatingInput));
      await tester.pump();

      expect(callbackCount, 1);
    });

    testWidgets('callback updates parent value', (tester) async {
      int currentValue = 0;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                return Column(
                  children: [
                    Text('Value: $currentValue'),
                    StarRatingInput(
                      value: currentValue,
                      onChanged: (value) => setState(() => currentValue = value),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      );

      // Initial value
      expect(find.text('Value: 0'), findsOneWidget);

      // Tap the rating input
      await tester.tap(find.byType(StarRatingInput));
      await tester.pumpAndSettle();

      // Value should have changed from 0
      expect(currentValue, isNot(0));
      expect(find.text('Value: $currentValue'), findsOneWidget);
    });
  });

  group('StarRatingInput - Value Display', () {
    testWidgets('value 0 shows all border stars', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: StarRatingInput(value: 0),
          ),
        ),
      );

      expect(find.byIcon(Icons.star_border), findsNWidgets(5));
    });

    testWidgets('value 1 shows 1 half star', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: StarRatingInput(value: 1),
          ),
        ),
      );

      expect(find.byIcon(Icons.star_half), findsOneWidget);
      expect(find.byIcon(Icons.star_border), findsNWidgets(4));
    });

    testWidgets('value 2 shows 1 filled star', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: StarRatingInput(value: 2),
          ),
        ),
      );

      expect(find.byIcon(Icons.star), findsOneWidget);
      expect(find.byIcon(Icons.star_border), findsNWidgets(4));
    });

    testWidgets('value 3 shows 1 filled and 1 half star', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: StarRatingInput(value: 3),
          ),
        ),
      );

      expect(find.byIcon(Icons.star), findsOneWidget);
      expect(find.byIcon(Icons.star_half), findsOneWidget);
      expect(find.byIcon(Icons.star_border), findsNWidgets(3));
    });

    testWidgets('value 4 shows 2 filled stars', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: StarRatingInput(value: 4),
          ),
        ),
      );

      expect(find.byIcon(Icons.star), findsNWidgets(2));
      expect(find.byIcon(Icons.star_border), findsNWidgets(3));
    });

    testWidgets('value 5 shows 2 filled and 1 half star', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: StarRatingInput(value: 5),
          ),
        ),
      );

      expect(find.byIcon(Icons.star), findsNWidgets(2));
      expect(find.byIcon(Icons.star_half), findsOneWidget);
      expect(find.byIcon(Icons.star_border), findsNWidgets(2));
    });

    testWidgets('value 6 shows 3 filled stars', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: StarRatingInput(value: 6),
          ),
        ),
      );

      expect(find.byIcon(Icons.star), findsNWidgets(3));
      expect(find.byIcon(Icons.star_border), findsNWidgets(2));
    });

    testWidgets('value 7 shows 3 filled and 1 half star', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: StarRatingInput(value: 7),
          ),
        ),
      );

      expect(find.byIcon(Icons.star), findsNWidgets(3));
      expect(find.byIcon(Icons.star_half), findsOneWidget);
      expect(find.byIcon(Icons.star_border), findsOneWidget);
    });

    testWidgets('value 8 shows 4 filled stars', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: StarRatingInput(value: 8),
          ),
        ),
      );

      expect(find.byIcon(Icons.star), findsNWidgets(4));
      expect(find.byIcon(Icons.star_border), findsOneWidget);
    });

    testWidgets('value 9 shows 4 filled and 1 half star', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: StarRatingInput(value: 9),
          ),
        ),
      );

      expect(find.byIcon(Icons.star), findsNWidgets(4));
      expect(find.byIcon(Icons.star_half), findsOneWidget);
      expect(find.byIcon(Icons.star_border), findsNothing);
    });

    testWidgets('value 10 shows 5 filled stars', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: StarRatingInput(value: 10),
          ),
        ),
      );

      expect(find.byIcon(Icons.star), findsNWidgets(5));
      expect(find.byIcon(Icons.star_border), findsNothing);
      expect(find.byIcon(Icons.star_half), findsNothing);
    });
  });

  group('StarRatingInput - Layout', () {
    testWidgets('uses Row with mainAxisSize min', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: StarRatingInput(value: 5),
          ),
        ),
      );

      final row = tester.widget<Row>(find.byType(Row));
      expect(row.mainAxisSize, MainAxisSize.min);
    });

    testWidgets('arranges stars horizontally', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: StarRatingInput(value: 5),
          ),
        ),
      );

      expect(find.byType(Row), findsOneWidget);
      expect(find.byType(Icon), findsNWidgets(5));
    });
  });

  group('StarRatingInput - Edge Cases', () {
    testWidgets('handles value changes', (tester) async {
      int currentValue = 0;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                return StarRatingInput(
                  value: currentValue,
                  onChanged: (value) => setState(() => currentValue = value),
                );
              },
            ),
          ),
        ),
      );

      // Start with 0
      expect(find.byIcon(Icons.star_border), findsNWidgets(5));

      // Change to 5
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                return StarRatingInput(
                  value: 5,
                  onChanged: (value) => setState(() => currentValue = value),
                );
              },
            ),
          ),
        ),
      );

      expect(find.byIcon(Icons.star), findsNWidgets(2));
      expect(find.byIcon(Icons.star_half), findsOneWidget);

      // Change to 10
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                return StarRatingInput(
                  value: 10,
                  onChanged: (value) => setState(() => currentValue = value),
                );
              },
            ),
          ),
        ),
      );

      expect(find.byIcon(Icons.star), findsNWidgets(5));
    });

    testWidgets('handles rapid value changes', (tester) async {
      int currentValue = 5;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                return StarRatingInput(
                  value: currentValue,
                  onChanged: (value) => setState(() => currentValue = value),
                );
              },
            ),
          ),
        ),
      );

      // Rapid changes
      for (int i = 10; i >= 0; i--) {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: StatefulBuilder(
                builder: (context, setState) {
                  return StarRatingInput(
                    value: i,
                    onChanged: (value) => setState(() => currentValue = value),
                  );
                },
              ),
            ),
          ),
        );
      }

      // Should settle on 0
      expect(find.byIcon(Icons.star_border), findsNWidgets(5));
    });

    testWidgets('asserts on invalid values - negative', (tester) async {
      expect(
        () => StarRatingInput(value: -1),
        throwsAssertionError,
      );
    });

    testWidgets('asserts on invalid values - greater than 10', (tester) async {
      expect(
        () => StarRatingInput(value: 11),
        throwsAssertionError,
      );
    });
  });
}
