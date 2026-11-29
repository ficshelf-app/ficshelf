import 'package:ficshelf/core/theme/themes.dart';
import 'package:ficshelf/core/widgets/app_state_view.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Widget wrap(Widget child, {bool disableAnimations = true}) {
    return M3ETheme(
      data: Themes.m3e,
      child: MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: disableAnimations),
          child: Scaffold(body: child),
        ),
      ),
    );
  }

  testWidgets('frames empty state icons in clover4Leaf and error states in puffy', (tester) async {
    await tester.pumpWidget(
      wrap(
        const AppStateView(
          icon: M3EIcons.shelves,
          title: 'No shelves yet',
          message: 'Create a shelf to organize your fics.',
        ),
      ),
    );

    final emptyShape = tester.widget<M3EShapeContainer>(find.byType(M3EShapeContainer));
    expect(emptyShape.kind, M3EShapeKind.clover4Leaf);

    var retried = false;
    await tester.pumpWidget(
      wrap(
        AppStateView.error(
          title: 'Failed to load',
          message: 'Check your connection.',
          onRetry: () => retried = true,
          compact: true,
        ),
      ),
    );

    final errorShape = tester.widget<M3EShapeContainer>(find.byType(M3EShapeContainer));
    expect(errorShape.kind, M3EShapeKind.puffy);
    expect(errorShape.color, Themes.m3e.colorScheme.errorContainer);

    await tester.tap(find.text('Try again'));
    expect(retried, isTrue);
  });
}
