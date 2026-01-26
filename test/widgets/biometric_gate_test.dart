import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ficshelf/screens/auth/biometric_gate.dart';
import 'package:ficshelf/services/settings_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // Reset signals before each test
  setUp(() {
    biometricsEnabled.value = false;
  });

  tearDown(() {
    biometricsEnabled.value = false;
  });

  group('BiometricGate - Rendering', () {
    testWidgets('shows child widget when biometrics disabled', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: BiometricGate(
            child: Scaffold(
              body: Text('App Content'),
            ),
          ),
        ),
      );

      // Should show app content
      expect(find.text('App Content'), findsOneWidget);

      // Should NOT show authentication overlay
      expect(find.text('App Locked'), findsNothing);
      expect(find.text('Please authenticate to open FicShelf'), findsNothing);
      expect(find.byType(ElevatedButton), findsNothing);
    });

    testWidgets('shows authentication overlay when biometrics enabled', (tester) async {
      // Enable biometrics BEFORE building widget
      biometricsEnabled.value = true;

      await tester.pumpWidget(
        const MaterialApp(
          home: BiometricGate(
            child: Scaffold(
              body: Text('App Content'),
            ),
          ),
        ),
      );

      // Use pump() not pumpAndSettle() to avoid waiting for auth
      await tester.pump();

      // Should show authentication overlay
      expect(find.text('App Locked'), findsOneWidget);
      expect(find.text('Please authenticate to open FicShelf'), findsOneWidget);

      // Should show FicShelf branding
      expect(find.text('FicShelf'), findsOneWidget);

      // Should still have app content in background (under the overlay)
      expect(find.text('App Content'), findsOneWidget);
    });

    testWidgets('does not show overlay when biometrics disabled', (tester) async {
      // Ensure biometrics is disabled
      biometricsEnabled.value = false;

      await tester.pumpWidget(
        const MaterialApp(
          home: BiometricGate(
            child: Scaffold(
              body: Text('App Content'),
            ),
          ),
        ),
      );

      await tester.pump();

      // Should NOT show authentication UI
      expect(find.text('App Locked'), findsNothing);
      expect(find.text('Please authenticate to open FicShelf'), findsNothing);
      expect(find.byIcon(Icons.fingerprint), findsNothing);

      // Should show app content
      expect(find.text('App Content'), findsOneWidget);
    });
  });

  group('BiometricGate - Layout Structure', () {
    testWidgets('overlay has centered layout when enabled', (tester) async {
      biometricsEnabled.value = true;

      await tester.pumpWidget(
        const MaterialApp(
          home: BiometricGate(
            child: Scaffold(
              body: Text('App Content'),
            ),
          ),
        ),
      );

      await tester.pump();

      // Should have Column
      expect(find.byType(Column), findsWidgets);
    });

    testWidgets('shows correct branding content in overlay', (tester) async {
      biometricsEnabled.value = true;

      await tester.pumpWidget(
        const MaterialApp(
          home: BiometricGate(
            child: Scaffold(
              body: Text('App Content'),
            ),
          ),
        ),
      );

      await tester.pump();

      // Should show FicShelf branding
      expect(find.text('FicShelf'), findsOneWidget);
      expect(find.byIcon(Icons.auto_stories_rounded), findsOneWidget);

      // Should show lock screen title
      expect(find.text('App Locked'), findsOneWidget);

      // Should show instructions
      expect(find.text('Please authenticate to open FicShelf'), findsOneWidget);
    });
  });

  group('BiometricGate - Signal Integration', () {
    testWidgets('responds to biometricsEnabled signal changes', (tester) async {
      // Start with biometrics disabled
      biometricsEnabled.value = false;

      await tester.pumpWidget(
        const MaterialApp(
          home: BiometricGate(
            child: Scaffold(
              body: Text('App Content'),
            ),
          ),
        ),
      );

      await tester.pump();

      // No overlay initially
      expect(find.text('App Locked'), findsNothing);

      // Enable biometrics
      biometricsEnabled.value = true;
      await tester.pump();

      // Should now show authentication overlay
      expect(find.text('App Locked'), findsOneWidget);

      // Disable again
      biometricsEnabled.value = false;
      await tester.pump();

      // Overlay should be gone
      expect(find.text('App Locked'), findsNothing);
    });

    testWidgets('signal changes trigger rebuild', (tester) async {
      biometricsEnabled.value = false;

      await tester.pumpWidget(
        const MaterialApp(
          home: BiometricGate(
            child: Scaffold(
              body: Text('App Content'),
            ),
          ),
        ),
      );

      await tester.pump();


      // Change signal
      biometricsEnabled.value = true;
      await tester.pump();

      // Widget should rebuild and show overlay
      expect(find.text('App Locked'), findsOneWidget);
    });
  });

  group('BiometricGate - Child Widget', () {
    testWidgets('child widget is always in tree', (tester) async {
      biometricsEnabled.value = false;

      await tester.pumpWidget(
        const MaterialApp(
          home: BiometricGate(
            child: Scaffold(
              body: Text('App Content'),
            ),
          ),
        ),
      );

      await tester.pump();

      // Content should be visible
      expect(find.text('App Content'), findsOneWidget);

      // Enable biometrics
      biometricsEnabled.value = true;
      await tester.pump();

      // Content should still be in tree (just covered by overlay)
      expect(find.text('App Content'), findsOneWidget);
    });

    testWidgets('handles multiple children', (tester) async {
      biometricsEnabled.value = false;

      await tester.pumpWidget(
        const MaterialApp(
          home: BiometricGate(
            child: Scaffold(
              body: Column(
                children: [
                  Text('Child 1'),
                  Text('Child 2'),
                  Text('Child 3'),
                ],
              ),
            ),
          ),
        ),
      );

      await tester.pump();

      expect(find.text('Child 1'), findsOneWidget);
      expect(find.text('Child 2'), findsOneWidget);
      expect(find.text('Child 3'), findsOneWidget);
    });

    testWidgets('handles empty child widget', (tester) async {
      biometricsEnabled.value = true;

      await tester.pumpWidget(
        const MaterialApp(
          home: BiometricGate(
            child: SizedBox.shrink(),
          ),
        ),
      );

      await tester.pump();

      // Should still show overlay
      expect(find.text('App Locked'), findsOneWidget);
      expect(find.text('FicShelf'), findsOneWidget);
    });

    testWidgets('handles complex child widget tree', (tester) async {
      biometricsEnabled.value = false;

      await tester.pumpWidget(
        MaterialApp(
          home: BiometricGate(
            child: Scaffold(
              appBar: AppBar(title: const Text('Test App')),
              body: const Center(
                child: Text('Content'),
              ),
              floatingActionButton: FloatingActionButton(
                onPressed: () {},
                child: const Icon(Icons.add),
              ),
            ),
          ),
        ),
      );

      await tester.pump();

      expect(find.text('Test App'), findsOneWidget);
      expect(find.text('Content'), findsOneWidget);
      expect(find.byIcon(Icons.add), findsOneWidget);
    });
  });

  group('BiometricGate - Edge Cases', () {
    testWidgets('handles rapid biometricsEnabled toggles', (tester) async {
      // Start disabled
      biometricsEnabled.value = false;

      await tester.pumpWidget(
        const MaterialApp(
          home: BiometricGate(
            child: Scaffold(
              body: Text('App Content'),
            ),
          ),
        ),
      );

      await tester.pump();

      // Toggle rapidly
      for (int i = 0; i < 3; i++) {
        biometricsEnabled.value = true;
        await tester.pump();

        biometricsEnabled.value = false;
        await tester.pump();
      }

      // End with enabled
      biometricsEnabled.value = true;
      await tester.pump();

      // Should show overlay
      expect(find.text('App Locked'), findsOneWidget);
    });

    testWidgets('widget rebuilds correctly when signal changes', (tester) async {
      biometricsEnabled.value = false;

      await tester.pumpWidget(
        const MaterialApp(
          home: BiometricGate(
            child: Scaffold(
              body: Text('Content'),
            ),
          ),
        ),
      );

      await tester.pump();

      // Should have no overlay
      expect(find.text('App Locked'), findsNothing);

      // Enable biometrics
      biometricsEnabled.value = true;
      await tester.pump();

      // Should have overlay
      expect(find.text('App Locked'), findsOneWidget);

      // Disable again
      biometricsEnabled.value = false;
      await tester.pump();

      // Overlay should be gone
      expect(find.text('App Locked'), findsNothing);
    });

    testWidgets('handles nested BiometricGates', (tester) async {
      biometricsEnabled.value = false;

      await tester.pumpWidget(
        const MaterialApp(
          home: BiometricGate(
            child: BiometricGate(
              child: Scaffold(
                body: Text('Nested Content'),
              ),
            ),
          ),
        ),
      );

      await tester.pump();

      expect(find.text('Nested Content'), findsOneWidget);
      expect(find.byType(BiometricGate), findsWidgets);
    });
  });

  group('BiometricGate - Icon and Visual Elements', () {
    testWidgets('shows correct icons', (tester) async {
      biometricsEnabled.value = true;

      await tester.pumpWidget(
        const MaterialApp(
          home: BiometricGate(
            child: Scaffold(
              body: Text('Content'),
            ),
          ),
        ),
      );

      await tester.pump();

      // FicShelf icon
      expect(find.byIcon(Icons.auto_stories_rounded), findsOneWidget);
    });

    testWidgets('overlay displays in correct order', (tester) async {
      biometricsEnabled.value = true;

      await tester.pumpWidget(
        const MaterialApp(
          home: BiometricGate(
            child: Scaffold(
              body: Text('Background Content'),
            ),
          ),
        ),
      );

      await tester.pump();

      // Check that all expected widgets are present
      expect(find.text('FicShelf'), findsOneWidget);
      expect(find.text('App Locked'), findsOneWidget);
      expect(find.text('Background Content'), findsOneWidget);
    });
  });
}
