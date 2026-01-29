import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Widget test helper utilities
class WidgetTestHelpers {
  /// Pumps a widget wrapped in MaterialApp with scaffold
  static Future<void> pumpWidgetUnderTest(
    WidgetTester tester,
    Widget widget, {
    ThemeData? theme,
    Locale? locale,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        locale: locale,
        home: Scaffold(
          body: widget,
        ),
      ),
    );
  }

  /// Waits for all animations to complete
  static Future<void> waitForAnimations(WidgetTester tester) async {
    await tester.pumpAndSettle();
  }

  /// Finds widget by text containing substring
  static Finder findTextContaining(String substring) {
    return find.byWidgetPredicate(
      (widget) =>
          widget is Text &&
          widget.data != null &&
          widget.data!.contains(substring),
    );
  }

  /// Enters text and submits
  static Future<void> enterTextAndSubmit(
    WidgetTester tester,
    Finder finder,
    String text, {
    TextInputAction action = TextInputAction.done,
  }) async {
    await tester.enterText(finder, text);
    await tester.testTextInput.receiveAction(action);
    await tester.pumpAndSettle();
  }

  /// Verifies scaffold messenger shows snackbar with text
  static void expectSnackBarWithText(String text) {
    expect(find.byType(SnackBar), findsOneWidget);
    expect(find.text(text), findsOneWidget);
  }
}
