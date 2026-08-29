import 'package:ficshelf/core/theme/themes.dart';
import 'package:ficshelf/core/widgets/m3e_snackbars_ex/app_snackbar.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  late BuildContext capturedContext;

  Future<void> pumpHost(WidgetTester tester) async {
    await tester.pumpWidget(
      M3ETheme(
        data: Themes.m3e,
        autoTheming: true,
        dynamicColoring: true,
        child: MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) {
                capturedContext = context;
                return const SizedBox.shrink();
              },
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('shows message and tone icon for each kind', (tester) async {
    await pumpHost(tester);

    final cases = {
      AppSnackbarKind.success: Icons.check_circle_outline,
      AppSnackbarKind.error: Icons.error_outline,
      AppSnackbarKind.info: Icons.info_outline,
    };
    for (final MapEntry(key: kind, value: icon) in cases.entries) {
      AppSnackbar.show(capturedContext, message: 'message-$kind', kind: kind);
      await tester.pumpAndSettle();
      expect(find.text('message-$kind'), findsOneWidget);
      expect(find.byIcon(icon), findsOneWidget);
    }

    AppSnackbar.hide();
    await tester.pumpAndSettle();
  });

  testWidgets('auto-dismisses after the timeout when not persisting', (tester) async {
    await pumpHost(tester);

    AppSnackbar.show(capturedContext, message: 'fleeting');
    await tester.pumpAndSettle();
    expect(find.text('fleeting'), findsOneWidget);

    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
    expect(find.text('fleeting'), findsNothing);
  });

  testWidgets('stays visible when persist is true', (tester) async {
    await pumpHost(tester);

    AppSnackbar.show(capturedContext, message: 'sticking around', persist: true);
    await tester.pumpAndSettle();

    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();
    expect(find.text('sticking around'), findsOneWidget);

    AppSnackbar.hide();
    await tester.pumpAndSettle();
  });

  testWidgets('a new bar replaces the current one', (tester) async {
    await pumpHost(tester);

    AppSnackbar.show(capturedContext, message: 'first');
    await tester.pumpAndSettle();
    AppSnackbar.show(capturedContext, message: 'second');
    await tester.pumpAndSettle();

    expect(find.text('first'), findsNothing);
    expect(find.text('second'), findsOneWidget);

    AppSnackbar.hide();
    await tester.pumpAndSettle();
  });

  testWidgets('tapping an action runs its callback and dismisses the bar', (tester) async {
    await pumpHost(tester);

    var tapped = false;
    AppSnackbar.show(
      capturedContext,
      message: 'with action',
      actions: [AppNotificationAction(label: 'Undo', onPressed: () => tapped = true)],
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();

    expect(tapped, isTrue);
    expect(find.text('with action'), findsNothing);
  });

  testWidgets('hide removes the bar immediately', (tester) async {
    await pumpHost(tester);

    AppSnackbar.show(capturedContext, message: 'dismiss me', persist: true);
    await tester.pumpAndSettle();
    expect(find.text('dismiss me'), findsOneWidget);

    AppSnackbar.hide();
    await tester.pumpAndSettle();
    expect(find.text('dismiss me'), findsNothing);
  });
}
