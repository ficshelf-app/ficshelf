import 'package:ficshelf/core/theme/themes.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/widgets/domain/read_chapter_form_field.dart';
import 'package:ficshelf/core/widgets/shell_bottom_bar.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // M3EIconButton defaults to `variant: filled` (changed upstream in the
  // material_3_expressive fork, commit "Align M3EIconButton with expressive
  // tokens and update default styling"). Every FicShelf call site was a plain
  // `IconButton` — i.e. transparent — before the M3E migration, so each one
  // now opts back into `standard` explicitly. These guards fail if someone
  // drops the opt-in, or if upstream flips the default again.
  group('icon button variant', () {
    testWidgets('read-chapter +/- buttons stay transparent', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(child: ReadChapterFormField(value: 3, maxValue: 10, onChanged: (_) {})),
          ),
        ),
      );
      await tester.pump();

      final buttons = tester.widgetList<M3EIconButton>(find.byType(M3EIconButton));
      expect(buttons, hasLength(2));
      for (final button in buttons) {
        expect(button.variant, M3EIconButtonVariant.standard);
      }
    });
  });

  group('toolbar height', () {
    test('theme container size matches the slot constant', () {
      // themes.dart and design_tokens.dart must agree or the pill is clipped
      // or floats off-centre inside its SizedBox.
      expect(Themes.m3e.toolbarTheme.containerSize, AppChrome.toolbarHeight);
    });

    testWidgets('shell bar renders the pill at the full slot height', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ShellBottomBar(currentIndex: 0, onSelect: (_) {}, onAdd: () {}),
          ),
        ),
      );
      await tester.pump();

      expect(find.byType(M3EToolbar), findsOneWidget);
      expect(tester.getSize(find.byType(M3EToolbar)).height, AppChrome.toolbarHeight);
    });

    // M3EFab defaults to `medium` (80dp), which is most of the bar's height
    // and visually swamps the pill. The shell FAB opts into `regular` (56dp).
    testWidgets('shell FAB stays subordinate to the toolbar', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ShellBottomBar(currentIndex: 0, onSelect: (_) {}, onAdd: () {}),
          ),
        ),
      );
      await tester.pump();

      final fab = tester.widget<M3EFab>(find.byType(M3EFab));
      expect(fab.size, M3EFabSize.regular);
      expect(tester.getSize(find.byType(M3EFab)).height, lessThan(AppChrome.toolbarHeight));
    });
  });
}
