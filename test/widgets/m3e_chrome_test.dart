import 'package:ficshelf/core/theme/themes.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/widgets/domain/read_chapter_form_field.dart';
import 'package:ficshelf/core/widgets/shell_bottom_bar.dart';
import 'package:ficshelf/features/library/widgets/library_scroll_to_top_fab.dart';
import 'package:material_3_expressive/components/navigation_rail/components/m3e_rail_item_button.dart';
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

    testWidgets('scroll to top minifab is positioned 6px above main FAB and centered', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            extendBody: true,
            bottomNavigationBar: ShellBottomBar(currentIndex: 1, onSelect: (_) {}, onAdd: () {}),
            body: Scaffold(
              floatingActionButton: LibraryScrollToTopFab(visible: true, onPressed: () {}),
              floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      final mainFab = find.byIcon(M3EIcons.add);
      final miniFab = find.byIcon(M3EIcons.arrow_upward_rounded);

      expect(mainFab, findsOneWidget);
      expect(miniFab, findsOneWidget);

      final mainFabContainer = find.ancestor(of: mainFab, matching: find.byType(M3EFab));
      final miniFabContainer = find.ancestor(of: miniFab, matching: find.byType(M3EFab));

      final mainRect = tester.getRect(mainFabContainer);
      final miniRect = tester.getRect(miniFabContainer);

      expect(mainRect.top - miniRect.bottom, 6.0);
      expect(miniRect.center.dx, closeTo(mainRect.center.dx, 0.5));
    });

    testWidgets('scroll to top minifab preserves 6px gap with bottom safe area padding', (
      tester,
    ) async {
      tester.view.padding = const FakeViewPadding(bottom: 34);
      addTearDown(tester.view.resetPadding);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            extendBody: true,
            bottomNavigationBar: ShellBottomBar(currentIndex: 1, onSelect: (_) {}, onAdd: () {}),
            body: Scaffold(
              floatingActionButton: LibraryScrollToTopFab(visible: true, onPressed: () {}),
              floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      final mainFab = find.ancestor(of: find.byIcon(M3EIcons.add), matching: find.byType(M3EFab));
      final miniFab = find.ancestor(
        of: find.byIcon(M3EIcons.arrow_upward_rounded),
        matching: find.byType(M3EFab),
      );

      final mainRect = tester.getRect(mainFab);
      final miniRect = tester.getRect(miniFab);

      expect(mainRect.top - miniRect.bottom, closeTo(6.0, 0.001));
      expect(miniRect.center.dx, closeTo(mainRect.center.dx, 0.5));
    });
  });

  group('navigation rail theme', () {
    test('drawer destinations use compact height with item spacing', () {
      final railTheme = Themes.m3e.navigationRailTheme;
      expect(railTheme.itemExpandedHeight, 48);
      expect(railTheme.expandedIndicatorHeight, 48);
      expect(railTheme.expandedIndicatorRadius, 24);
      expect(railTheme.expandedItemGap, AppSpacing.xs);
      expect(railTheme.expandedItemInset, AppSpacing.md);
      expect(railTheme.indicatorLeading, AppSpacing.md);
      expect(railTheme.indicatorTrailing, AppSpacing.md);
      expect(railTheme.indicatorFillsWidth, isTrue);
      expect(railTheme.topSpace, AppSpacing.md);
    });

    testWidgets('rail renders destinations at compact height with item gap and reduced inset', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: M3ETheme(
            data: Themes.m3e,
            child: Scaffold(
              body: M3ENavigationRail(
                type: M3ENavigationRailType.alwaysExpand,
                selectedIndex: 0,
                onDestinationSelected: (_) {},
                sections: const [
                  M3ENavigationRailSection(
                    destinations: [
                      M3ENavigationRailDestination(
                        icon: Icon(M3EIcons.dashboard),
                        label: 'Dashboard',
                      ),
                      M3ENavigationRailDestination(
                        icon: Icon(M3EIcons.collections_bookmark),
                        label: 'Library',
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      final firstDest = find.text('Dashboard');
      final secondDest = find.text('Library');
      expect(firstDest, findsOneWidget);
      expect(secondDest, findsOneWidget);

      final firstItem = find
          .ancestor(of: firstDest, matching: find.byType(M3ERailItemButton))
          .first;
      final secondItem = find
          .ancestor(of: secondDest, matching: find.byType(M3ERailItemButton))
          .first;

      final firstItemRect = tester.getRect(firstItem);
      final secondItemRect = tester.getRect(secondItem);

      expect(firstItemRect.height, 48);
      expect(secondItemRect.height, 48);
      expect(secondItemRect.top - firstItemRect.bottom, AppSpacing.xs);

      final railLeft = tester.getTopLeft(find.byType(M3ENavigationRail)).dx;
      final iconLeft = tester.getTopLeft(find.byIcon(M3EIcons.dashboard)).dx;
      expect(iconLeft - railLeft, AppSpacing.md + AppSpacing.md);

      final railWidth = tester.getSize(find.byType(M3ENavigationRail)).width;
      final firstPill = find.descendant(of: firstItem, matching: find.byType(DecoratedBox)).first;
      expect(tester.getSize(firstPill).width, railWidth - (2 * AppSpacing.md));
    });
  });
}
