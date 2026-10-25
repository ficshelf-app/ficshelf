import 'package:auto_route/auto_route.dart';
import 'package:ficshelf/core/navigation/shell_navigation.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/features/library/library_memory.dart';
import 'package:ficshelf/layout.dart' show LayoutScreen;
import 'package:ficshelf/router.gr.dart';
import 'package:material_3_expressive/components/navigation_rail/components/m3e_rail_item_button.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

/// Scope exposing an `open()` callback that opens the shell navigation
/// drawer. Installed by [LayoutScreen] above [AutoTabsScaffold] so tab
/// screens can open the drawer from their own AppBars.
class ShellDrawerScope extends InheritedWidget {
  const new({required this.openDrawer, required super.child, super.key});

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
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return M3EIconButton(
      icon: const Icon(M3EIcons.menu),
      tooltip: 'Navigation menu',
      onPressed: () => ShellDrawerScope.open(context),
      variant: .standard,
    );
  }
}

/// Custom shell drawer: a side-sheet-styled panel (header, close action,
/// rounded visible edge) sliding in from the left, hosting an always
/// expanded [M3ENavigationRail]. Settings lives in its own rail section
/// (separated from the primary destinations), and the random-unread action
/// ([onLucky]) is a rail destination.
class ShellDrawer extends StatelessWidget {
  const new({required this.onLucky, super.key});

  final VoidCallback onLucky;

  static final List<String> _destinations = [
    DashboardRoute.name,
    LibraryRoute.name,
    ShelvesRoute.name,
    MilestonesRoute.name,
    TrashRoute.name,
  ];

  PageRouteInfo _routeFor(int index) => switch (index) {
    1 => libraryMemory.query.toRoute(),
    2 => const ShelvesRoute(),
    3 => const MilestonesRoute(),
    4 => const TrashRoute(),
    _ => DashboardRoute(),
  };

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
    final router = context.router;
    _leaveDrawer(context, () async => router.goToShellDestination(_routeFor(index)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = M3ETheme.of(context);
    final sheetTheme = theme.sideSheetTheme;
    final scheme = theme.colorScheme;
    final activeRoute = context.router.topRoute.name;

    return Container(
      width: sheetTheme.width,
      height: double.infinity,
      decoration: BoxDecoration(color: sheetTheme.containerColor(scheme, .modal)),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: .stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xs,
                AppSpacing.md,
                AppSpacing.sm,
                AppSpacing.xs,
              ),
              child: Row(
                children: [
                  M3EIconButton(
                    icon: const Icon(M3EIcons.menu),
                    tooltip: 'Close menu',
                    onPressed: () => Navigator.of(context).maybePop(),
                    variant: .standard,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: Text(
                      'FicShelf',
                      style: sheetTheme.headlineStyle(theme.typeScale, scheme),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: M3ENavigationRail(
                scrollable: false,
                type: M3ENavigationRailType.alwaysExpand,
                selectedIndex: _destinations.indexOf(activeRoute),
                onDestinationSelected: (index) => _onDestinationSelected(context, index),
                trailing: Padding(
                  padding: const .only(bottom: AppSpacing.sm),
                  child: M3ERailItemButton(
                    icon: const Icon(M3EIcons.settings),
                    label: 'Settings',
                    expanded: true,
                    labelBehavior: M3ENavigationRailLabelBehavior.alwaysShow,
                    isSelected: activeRoute == SettingsRoute.name,
                    onPressed: () => _leaveDrawer(
                      context,
                      () async => context.router.goToShellDestination(const SettingsRoute()),
                    ),
                  ),
                ),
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
