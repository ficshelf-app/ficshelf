import 'package:auto_route/auto_route.dart';
import 'package:material_3_expressive/components/navigation_rail/components/m3e_rail_item_button.dart';
import 'package:material_3_expressive/components/navigation_rail/enums/m3e_navigation_rail_enums.dart';
import 'package:material_3_expressive/components/navigation_rail/models/m3e_navigation_rail_destination.dart';
import 'package:material_3_expressive/components/navigation_rail/models/m3e_navigation_rail_section.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

/// Scope exposing an `open()` callback that opens the shell navigation
/// drawer. Installed by [LayoutScreen] above [AutoTabsScaffold] so tab
/// screens can open the drawer from their own AppBars.
class ShellDrawerScope extends InheritedWidget {
  const ShellDrawerScope({required this.openDrawer, required super.child, super.key});

  final VoidCallback openDrawer;

  static ShellDrawerScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ShellDrawerScope>();

  static void open(BuildContext context) {
    final scope = maybeOf(context);
    if (scope != null) {
      scope.openDrawer();
    }
  }

  @override
  bool updateShouldNotify(ShellDrawerScope oldWidget) => openDrawer != oldWidget.openDrawer;
}

/// Hamburger that opens the shell navigation drawer. Rendered as the
/// leading widget of each tab screen's AppBar.
class ShellDrawerButton extends StatelessWidget {
  const ShellDrawerButton({super.key});

  @override
  Widget build(BuildContext context) {
    return M3EIconButton(
      icon: const Icon(M3EIcons.menu),
      tooltip: 'Navigation menu',
      onPressed: () => ShellDrawerScope.open(context),
    );
  }
}

/// Custom shell drawer: a side-sheet-styled panel (header, close action,
/// rounded visible edge) sliding in from the left, hosting an always
/// expanded [M3ENavigationRail]. Settings lives in its own rail section
/// (separated from the primary destinations), and the random-unread action
/// ([onLucky]) is a rail destination.
class ShellDrawer extends StatelessWidget {
  const ShellDrawer({super.key, required this.onLucky});

  final VoidCallback onLucky;

  int _selectedIndexFor(int activeIndex) {
    return switch (activeIndex) {
      0 => 0,
      1 => 1,
      5 => 2,
      4 => 3,
      3 => 4,
      _ => -1,
    };
  }

  int _tabForDestination(int index) {
    return switch (index) {
      0 => 0,
      1 => 1,
      2 => 5,
      3 => 4,
      4 => 3,
      _ => 0,
    };
  }

  Future<void> _leaveDrawer(BuildContext context, Future<void> Function() run) async {
    Navigator.of(context).pop();
    await Future<void>.delayed(.zero);
    if (context.mounted) {
      await run();
    }
  }

  void _onDestinationSelected(BuildContext context, int index) {
    if (index == 5) {
      _leaveDrawer(context, () async => onLucky());
      return;
    }
    final tab = _tabForDestination(index);
    _leaveDrawer(context, () async => context.tabsRouter.setActiveIndex(tab));
  }

  @override
  Widget build(BuildContext context) {
    final theme = M3ETheme.of(context);
    final sheetTheme = theme.sideSheetTheme;
    final scheme = theme.colorScheme;
    final activeIndex = context.tabsRouter.activeIndex;

    return Container(
      width: sheetTheme.width,
      height: double.infinity,
      decoration: BoxDecoration(color: sheetTheme.containerColor(scheme)),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: .stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 18, 8, 4),
              child: Row(
                children: [
                  M3EIconButton(
                    icon: const Icon(M3EIcons.menu),
                    tooltip: 'Close menu',
                    onPressed: () => Navigator.of(context).maybePop(),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text('FicShelf', style: sheetTheme.titleStyle(theme.typeScale, scheme)),
                  ),
                ],
              ),
            ),
            Expanded(
              child: M3ENavigationRail(
                scrollable: false,
                type: M3ENavigationRailType.alwaysExpand,
                labelBehavior: M3ENavigationRailLabelBehavior.alwaysShow,
                selectedIndex: _selectedIndexFor(activeIndex),
                onDestinationSelected: (index) => _onDestinationSelected(context, index),
                trailingAtBottom: true,
                trailing: M3ERailItemButton(
                  icon: const Icon(M3EIcons.settings),
                  label: 'Settings',
                  expanded: true,
                  labelBehavior: M3ENavigationRailLabelBehavior.alwaysShow,
                  isSelected: activeIndex == 2,
                  onPressed: () =>
                      _leaveDrawer(context, () async => context.tabsRouter.setActiveIndex(2)),
                ),
                sections: [
                  const M3ENavigationRailSection(
                    destinations: [
                      M3ENavigationRailDestination(
                        icon: Icon(M3EIcons.dashboard),
                        label: 'Dashboard',
                      ),
                      M3ENavigationRailDestination(
                        icon: Icon(M3EIcons.collections_bookmark),
                        label: 'Library',
                      ),
                      M3ENavigationRailDestination(
                        icon: Icon(M3EIcons.bookmarks),
                        label: 'Shelves',
                      ),
                      M3ENavigationRailDestination(
                        icon: Icon(M3EIcons.emoji_events),
                        label: 'Milestones',
                      ),
                      M3ENavigationRailDestination(
                        icon: Icon(M3EIcons.delete_sweep),
                        label: 'Trash',
                      ),
                      M3ENavigationRailDestination(
                        icon: Icon(M3EIcons.casino),
                        label: 'Feeling Lucky',
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
