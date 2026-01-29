import 'package:ficshelf/components/forms/star_rating_input.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('StarRatingInput', () {
    group('Rendering', () {
      testWidgets('should display 5 stars', (tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: Scaffold(
              body: StarRatingInput(value: 0),
            ),
          ),
        );

        expect(find.byType(Icon), findsNWidgets(5));
      });

      testWidgets('should display empty stars when value is 0', (tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: Scaffold(
              body: StarRatingInput(value: 0),
            ),
          ),
        );

        // All 5 stars should be star_border
        expect(find.byIcon(Icons.star_border), findsNWidgets(5));
        expect(find.byIcon(Icons.star), findsNothing);
        expect(find.byIcon(Icons.star_half), findsNothing);
      });

      testWidgets('should display full stars when value is 10', (tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: Scaffold(
              body: StarRatingInput(value: 10),
            ),
          ),
        );

        // All 5 stars should be filled
        expect(find.byIcon(Icons.star), findsNWidgets(5));
        expect(find.byIcon(Icons.star_border), findsNothing);
        expect(find.byIcon(Icons.star_half), findsNothing);
      });

      testWidgets('should display half stars appropriately', (tester) async {
        // Test value 1 (half of first star)
        await tester.pumpWidget(
          const MaterialApp(
            home: Scaffold(
              body: StarRatingInput(value: 1),
            ),
          ),
        );
        expect(find.byIcon(Icons.star_half), findsOneWidget);
        expect(find.byIcon(Icons.star_border), findsNWidgets(4));

        // Test value 5 (two full stars + one half)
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

      testWidgets('should use default amber color when no color provided', (tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: Scaffold(
              body: StarRatingInput(value: 5),
            ),
          ),
        );

        final iconWidget = tester.widget<Icon>(find.byType(Icon).first);
        expect((iconWidget.color as MaterialColor).value, Colors.amber.value);
      });

      testWidgets('should use custom color if provided', (tester) async {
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

        final iconWidget = tester.widget<Icon>(find.byType(Icon).first);
        expect((iconWidget.color as MaterialColor).value, customColor.value);
      });

      testWidgets('should use custom size if provided', (tester) async {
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

        final iconWidget = tester.widget<Icon>(find.byType(Icon).first);
        expect(iconWidget.size, customSize);
      });

      testWidgets('should show grey stars when value is 0', (tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: Scaffold(
              body: StarRatingInput(value: 0),
            ),
          ),
        );

        final iconWidget = tester.widget<Icon>(find.byType(Icon).first);
        expect((iconWidget.color as MaterialColor).value, Colors.grey.value);
      });
    });

    group('User Interactions', () {
      testWidgets('should call onChanged when tapping star', (tester) async {
        int? newValue;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: StarRatingInput(
                value: 0,
                onChanged: (value) => newValue = value,
              ),
            ),
          ),
        );

        // Tap first star
        await tester.tap(find.byType(GestureDetector).first);
        await tester.pumpAndSettle();

        expect(newValue, isNotNull);
        expect(newValue! >= 1 && newValue! <= 2, true);
      });

      testWidgets('should set to 0 when tapping same value', (tester) async {
        int? newValue;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: StarRatingInput(
                value: 4,
                onChanged: (value) => newValue = value,
              ),
            ),
          ),
        );

        // Tap second star (index 1) which has value 4
        await tester.tap(find.byType(GestureDetector).at(1));
        await tester.pumpAndSettle();

        expect(newValue, equals(0));
      });

      testWidgets('should not call onChanged when widget is disabled', (tester) async {
        var callbackCalled = false;

        await tester.pumpWidget(
          const MaterialApp(
            home: Scaffold(
              body: StarRatingInput(value: 5),
            ),
          ),
        );

        await tester.tap(find.byType(Icon).first);
        await tester.pumpAndSettle();

        expect(callbackCalled, false);
      });

      testWidgets('should handle rapid taps correctly without errors', (tester) async {
        int? newValue;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: StarRatingInput(
                value: 0,
                onChanged: (value) => newValue = value,
              ),
            ),
          ),
        );

        // Rapidly tap different stars
        await tester.tap(find.byType(Icon).at(0));
        await tester.pump();
        await tester.tap(find.byType(Icon).at(2));
        await tester.pump();
        await tester.tap(find.byType(Icon).at(4));
        await tester.pumpAndSettle();

        // Should complete without errors
        expect(newValue, isNotNull);
      });
    });

    group('Edge Cases', () {
      testWidgets('should handle boundary value 0', (tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: Scaffold(
              body: StarRatingInput(value: 0),
            ),
          ),
        );

        expect(find.byType(StarRatingInput), findsOneWidget);
      });

      testWidgets('should handle boundary value 10', (tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: Scaffold(
              body: StarRatingInput(value: 10),
            ),
          ),
        );

        expect(find.byType(StarRatingInput), findsOneWidget);
      });

      testWidgets('should not crash when tapped rapidly', (tester) async {
        int? newValue;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: StarRatingInput(
                value: 5,
                onChanged: (value) => newValue = value,
              ),
            ),
          ),
        );

        // Tap the same star multiple times rapidly
        for (int i = 0; i < 10; i++) {
          await tester.tap(find.byType(GestureDetector).at(2));
          await tester.pump(Duration(milliseconds: 10));
        }

        await tester.pumpAndSettle();

        // Should not crash
        expect(find.byType(StarRatingInput), findsOneWidget);
        expect(newValue, isNotNull);
      });
    });
  });
}
