import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:ficshelf/core/database/fics_dao.dart';
import 'package:ficshelf/core/navigation/library_search_focus.dart';
import 'package:ficshelf/core/navigation/shell_navigation.dart';
import 'package:ficshelf/core/navigation/shell_transitions.dart';
import 'package:ficshelf/core/utils/app_notifications.dart';
import 'package:ficshelf/core/widgets/shell_bottom_bar.dart';
import 'package:ficshelf/core/widgets/shell_drawer.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/prototype/responsive/prototype_shell_rail.dart';
import 'package:ficshelf/prototype/responsive/responsive.dart';
import 'package:ficshelf/router.gr.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_ui/material_ui.dart';

@RoutePage()
class LayoutScreen extends HookWidget {
  const new({super.key});

  static final _shellScaffoldKey = GlobalKey<ScaffoldState>();
  static const Set<String> _readingColumnRoutes = {MilestonesRoute.name, TrashRoute.name};

  void _openDrawer() => _shellScaffoldKey.currentState?.openDrawer();

  Future<void> _showLucky(BuildContext context) async {
    final db = getIt<FicsDao>();
    try {
      final fic = await db.getRandomUnread();
      if (!context.mounted) return;
      if (fic == null) {
        AppNotifications.showInfo(context, 'No unread fics to discover. Add some to get started');
      } else {
        unawaited(context.router.push(DetailsRoute(ficId: fic.id, initialFic: fic)));
      }
    } finally {
      if (context.mounted) {
        _shellScaffoldKey.currentState?.closeDrawer();
      }
    }
  }

  void _openAdd(BuildContext context) {
    context.router.push(AddRoute());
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
        final rail = showsRail(context);
        final page = ShellCoverScope(
          covered: ModalRoute.isCurrentOf(context) != true,
          child: content,
        );
        return ShellDrawerScope(
          openDrawer: _openDrawer,
          child: Scaffold(
            key: _shellScaffoldKey,
            extendBody: true,
            body: rail
                ? Row(
                    children: [
                      PrototypeShellRail(
                        onAdd: () => _openAdd(context),
                        onLucky: () => _showLucky(context),
                      ),
                      Expanded(
                        child: _readingColumnRoutes.contains(router.topRoute.name)
                            ? ReadingColumn(child: page)
                            : page,
                      ),
                    ],
                  )
                : page,
            drawer: ShellDrawer(onLucky: () => _showLucky(context)),
            bottomNavigationBar: rail
                ? null
                : ShellBottomBar(
                    currentIndex: ShellDestinations.bottomBar.indexWhere(
                      (d) => d.name == router.topRoute.name,
                    ),
                    onSelect: (index) {
                      final destination = ShellDestinations.bottomBar[index];
                      if (destination == ShellDestinations.library &&
                          router.topRoute.name == LibraryRoute.name) {
                        requestLibrarySearchFocus();
                        return;
                      }
                      router.goToShellDestination(destination.route());
                    },
                    onAdd: () => _openAdd(context),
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
