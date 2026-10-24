import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:ficshelf/core/database/fics_dao.dart';
import 'package:ficshelf/core/navigation/shell_navigation.dart';
import 'package:ficshelf/core/navigation/shell_transitions.dart';
import 'package:ficshelf/core/utils/app_notifications.dart';
import 'package:ficshelf/core/widgets/domain/add_dialog.dart';
import 'package:ficshelf/core/widgets/shell_bottom_bar.dart';
import 'package:ficshelf/core/widgets/shell_drawer.dart';
import 'package:ficshelf/features/library/library_memory.dart';
import 'package:ficshelf/features/library/library_search_focus.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/router.gr.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_ui/material_ui.dart';

@RoutePage()
class LayoutScreen extends HookWidget {
  const new({super.key});
  static const dashboardIndex = 0;
  static const libraryIndex = 1;
  static const settingsIndex = 2;

  static final _shellScaffoldKey = GlobalKey<ScaffoldState>();

  void _openDrawer() => _shellScaffoldKey.currentState?.openDrawer();

  Future<void> _showLucky(BuildContext context) async {
    final db = getIt<FicsDao>();
    try {
      final fic = await db.getRandomUnread();
      if (!context.mounted) return;
      if (fic == null) {
        AppNotifications.showInfo(context, 'No unread fics to discover! Add some to get started.');
      } else {
        unawaited(context.router.push(DetailsRoute(ficId: fic.id)));
      }
    } finally {
      if (context.mounted) {
        _shellScaffoldKey.currentState?.closeDrawer();
      }
    }
  }

  void _showAddDialog(BuildContext context) {
    FicAddDialog.show(context);
  }

  @override
  Widget build(BuildContext context) {
    final routeChanges = useValueNotifier(0);
    useListenable(routeChanges);

    return AutoRouter(
      navigatorObservers: () => [
        _RouteChangeObserver(() {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (context.mounted) routeChanges.value++;
          });
        }),
      ],
      builder: (context, content) {
        final router = context.router;
        return ShellDrawerScope(
          openDrawer: _openDrawer,
          child: Scaffold(
            key: _shellScaffoldKey,
            extendBody: true,
            body: ShellCoverScope(covered: ModalRoute.isCurrentOf(context) != true, child: content),
            drawer: ShellDrawer(onLucky: () => _showLucky(context)),
            bottomNavigationBar: ShellBottomBar(
              currentIndex: switch (router.topRoute.name) {
                final name when name == DashboardRoute.name => dashboardIndex,
                final name when name == LibraryRoute.name => libraryIndex,
                final name when name == SettingsRoute.name => settingsIndex,
                _ => -1,
              },
              onSelect: (index) {
                if (index == libraryIndex && router.topRoute.name == LibraryRoute.name) {
                  requestLibrarySearchFocus();
                  return;
                }
                router.goToShellDestination(switch (index) {
                  libraryIndex => libraryMemory.query.toRoute(),
                  settingsIndex => const SettingsRoute(),
                  _ => DashboardRoute(),
                });
              },
              onAdd: () => _showAddDialog(context),
            ),
          ),
        );
      },
    );
  }
}

class _RouteChangeObserver extends NavigatorObserver {
  new(this.onChange);

  final VoidCallback onChange;

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) => onChange();

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) => onChange();

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) => onChange();

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) => onChange();
}
