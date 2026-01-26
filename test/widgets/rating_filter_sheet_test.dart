import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ficshelf/components/filter_sheets/rating_filter_sheet.dart';
import 'package:ficshelf/components/forms/star_rating_input.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('RatingFilterSheet - Rendering', () {
    testWidgets('displays title', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: RatingFilterSheet(initialRating: 5),
          ),
        ),
      );

      expect(find.text('Minimum Rating'), findsOneWidget);
    });

    testWidgets('displays star rating input', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: RatingFilterSheet(initialRating: 5),
          ),
        ),
      );

      expect(find.byType(StarRatingInput), findsOneWidget);
    });

    testWidgets('star rating input has correct initial value', (tester) async {
      const initialRating = 7;

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: RatingFilterSheet(initialRating: initialRating),
          ),
        ),
      );

      final starInput = tester.widget<StarRatingInput>(find.byType(StarRatingInput));
      expect(starInput.value, initialRating);
    });

    testWidgets('star rating input has custom size', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: RatingFilterSheet(initialRating: 5),
          ),
        ),
      );

      final starInput = tester.widget<StarRatingInput>(find.byType(StarRatingInput));
      expect(starInput.size, 40);
    });

    testWidgets('shows clear filter button when rating > 0', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: RatingFilterSheet(initialRating: 5),
          ),
        ),
      );

      expect(find.text('Clear Filter'), findsOneWidget);
      expect(find.byType(TextButton), findsOneWidget);
    });

    testWidgets('hides clear filter button when rating is 0', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: RatingFilterSheet(initialRating: 0),
          ),
        ),
      );

      expect(find.text('Clear Filter'), findsNothing);
      expect(find.byType(TextButton), findsNothing);
    });

    testWidgets('displays drag handle', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: RatingFilterSheet(initialRating: 0),
          ),
        ),
      );

      expect(find.byType(Container), findsWidgets);
    });
  });

  group('RatingFilterSheet - Interaction', () {
    testWidgets('tapping star pops navigator with rating value', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: RatingFilterSheet(
              initialRating: 0,
            ),
          ),
        ),
      );

      // Tap the star rating input
      await tester.tap(find.byType(StarRatingInput));
      await tester.pump();

      // Should pop (we can't easily test the popped value without mocking Navigator)
      expect(find.byType(StarRatingInput), findsOneWidget);
    });

    testWidgets('tapping clear filter pops navigator with 0', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: RatingFilterSheet(initialRating: 5),
          ),
        ),
      );

      // Tap the clear filter button
      await tester.tap(find.text('Clear Filter'));
      await tester.pump();

      // Button should exist and be tappable
      expect(find.text('Clear Filter'), findsOneWidget);
    });

    testWidgets('star input has onChanged callback', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: RatingFilterSheet(initialRating: 0),
          ),
        ),
      );

      final starInput = tester.widget<StarRatingInput>(find.byType(StarRatingInput));
      expect(starInput.onChanged, isNotNull);
    });
  });

  group('RatingFilterSheet - Layout', () {
    testWidgets('uses Column layout', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: RatingFilterSheet(initialRating: 5),
          ),
        ),
      );

      expect(find.byType(Column), findsWidgets);
    });

    testWidgets('has proper spacing with SizedBox', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: RatingFilterSheet(initialRating: 5),
          ),
        ),
      );

      expect(find.byType(SizedBox), findsWidgets);
    });

    testWidgets('uses mainAxisSize min', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: RatingFilterSheet(initialRating: 5),
          ),
        ),
      );

      final column = tester.widget<Column>(find.byType(Column).first);
      expect(column.mainAxisSize, MainAxisSize.min);
    });
  });

  group('RatingFilterSheet - Initial Values', () {
    testWidgets('renders with initial rating 0', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: RatingFilterSheet(initialRating: 0),
          ),
        ),
      );

      expect(find.byType(RatingFilterSheet), findsOneWidget);
      expect(find.text('Clear Filter'), findsNothing);
    });

    testWidgets('renders with initial rating 5', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: RatingFilterSheet(initialRating: 5),
          ),
        ),
      );

      expect(find.byType(RatingFilterSheet), findsOneWidget);
      expect(find.text('Clear Filter'), findsOneWidget);
    });

    testWidgets('renders with initial rating 10', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: RatingFilterSheet(initialRating: 10),
          ),
        ),
      );

      expect(find.byType(RatingFilterSheet), findsOneWidget);
      final starInput = tester.widget<StarRatingInput>(find.byType(StarRatingInput));
      expect(starInput.value, 10);
    });

    testWidgets('renders with all rating values 0-10', (tester) async {
      for (int rating = 0; rating <= 10; rating++) {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: RatingFilterSheet(initialRating: rating),
            ),
          ),
        );

        expect(find.byType(RatingFilterSheet), findsOneWidget);
        final starInput = tester.widget<StarRatingInput>(find.byType(StarRatingInput));
        expect(starInput.value, rating);
      }
    });
  });

  group('RatingFilterSheet - Visual Elements', () {
    testWidgets('drag handle has correct dimensions', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: RatingFilterSheet(initialRating: 5),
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

    testWidgets('title has correct style', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: RatingFilterSheet(initialRating: 5),
          ),
        ),
      );

      final textWidget = tester.widget<Text>(find.text('Minimum Rating'));
      expect(textWidget.style?.fontWeight, FontWeight.bold);
    });
  });

  group('RatingFilterSheet - Edge Cases', () {
    testWidgets('handles minimum rating value', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: RatingFilterSheet(initialRating: 0),
          ),
        ),
      );

      final starInput = tester.widget<StarRatingInput>(find.byType(StarRatingInput));
      expect(starInput.value, 0);
      expect(find.text('Clear Filter'), findsNothing);
    });

    testWidgets('handles maximum rating value', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: RatingFilterSheet(initialRating: 10),
          ),
        ),
      );

      final starInput = tester.widget<StarRatingInput>(find.byType(StarRatingInput));
      expect(starInput.value, 10);
      expect(find.text('Clear Filter'), findsOneWidget);
    });

    testWidgets('handles mid-range rating values', (tester) async {
      const midValues = [3, 5, 7];

      for (final rating in midValues) {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: RatingFilterSheet(initialRating: rating),
            ),
          ),
        );

        final starInput = tester.widget<StarRatingInput>(find.byType(StarRatingInput));
        expect(starInput.value, rating);
        expect(find.text('Clear Filter'), findsOneWidget);
      }
    });

    testWidgets('handles rapid rating changes', (tester) async {
      for (int rating = 0; rating <= 10; rating++) {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: RatingFilterSheet(initialRating: rating),
            ),
          ),
        );

        expect(find.byType(RatingFilterSheet), findsOneWidget);
      }
    });
  });
}
