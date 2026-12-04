import 'package:auto_route/auto_route.dart';
import 'package:ficshelf/core/navigation/library_memory.dart';
import 'package:ficshelf/core/navigation/library_search_focus.dart';
import 'package:ficshelf/core/navigation/shell_transitions.dart';
import 'package:ficshelf/router.gr.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

typedef ShellDestination = ({
  String name,
  String label,
  IconData icon,
  PageRouteInfo Function() route,
});

abstract final class ShellDestinations {
  static const ShellDestination dashboard = (
    name: DashboardRoute.name,
    label: 'Dashboard',
    icon: M3EIcons.dashboard,
    route: DashboardRoute.new,
  );
  static const ShellDestination library = (
    name: LibraryRoute.name,
    label: 'Library',
    icon: M3EIcons.collections_bookmark,
    route: _libraryRoute,
  );
  static const ShellDestination shelves = (
    name: ShelvesRoute.name,
    label: 'Shelves',
    icon: M3EIcons.bookmarks,
    route: ShelvesRoute.new,
  );
  static const ShellDestination milestones = (
    name: MilestonesRoute.name,
    label: 'Milestones',
    icon: M3EIcons.emoji_events,
    route: MilestonesRoute.new,
  );
  static const ShellDestination trash = (
    name: TrashRoute.name,
    label: 'Trash',
    icon: M3EIcons.delete_sweep,
    route: TrashRoute.new,
  );
  static const ShellDestination settings = (
    name: SettingsRoute.name,
    label: 'Settings',
    icon: M3EIcons.settings,
    route: SettingsRoute.new,
  );

  static const drawer = <ShellDestination>[dashboard, library, shelves, milestones, trash];
  static const bottomBar = <ShellDestination>[dashboard, library, settings];
  static const all = <ShellDestination>[...drawer, settings];

  static PageRouteInfo _libraryRoute() => libraryMemory.query.toRoute();
}

extension ShellNavigation on StackRouter {
  void selectShellDestination(ShellDestination destination) {
    if (destination == ShellDestinations.library && topRoute.name == LibraryRoute.name) {
      requestLibrarySearchFocus();
    } else {
      goToShellDestination(destination.route());
    }
  }

  void goToShellDestination(PageRouteInfo target) {
    if (topRoute.name == target.routeName) return;
    if (target.routeName == DashboardRoute.name) {
      popUntilRoot();
    } else if (topRoute.name == DashboardRoute.name) {
      prepareShellTransition(from: topRoute.name, to: target.routeName);
      push(target);
    } else {
      prepareShellTransition(from: topRoute.name, to: target.routeName);
      replaceAll([DashboardRoute(), target]);
    }
  }
}
