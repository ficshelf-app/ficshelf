import 'package:auto_route/auto_route.dart';
import 'package:ficshelf/core/widgets/m3e_surfaces.dart';
import 'package:ficshelf/core/database/fics_dao.dart';
import 'package:ficshelf/core/widgets/domain/add_dialog.dart';
import 'package:ficshelf/core/widgets/shell_bottom_bar.dart';
import 'package:ficshelf/core/widgets/shell_drawer.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/router.gr.dart';
import 'package:ficshelf/features/library/library_search_focus.dart';
import 'package:ficshelf/core/utils/app_notifications.dart';
import 'package:flutter/material.dart' as legacy;
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

@RoutePage()
class LayoutScreen extends StatelessWidget {
  static const dashboardIndex = 0;
  static const libraryIndex = 1;
  static const settingsIndex = 2;

  static final _shellScaffoldKey = legacy.GlobalKey<legacy.ScaffoldState>();

  const LayoutScreen({super.key});

  void _openDrawer() => _shellScaffoldKey.currentState?.openDrawer();

  Future<void> _showLucky(BuildContext context) async {
    final db = getIt<FicsDao>();
    try {
      final fic = await db.getRandomUnread();
      if (!context.mounted) return;
      if (fic == null) {
        AppNotifications.showInfo(context, 'No unread fics to discover! Add some to get started.');
      } else {
        context.router.push(DetailsRoute(ficId: fic.id));
      }
    } finally {
      if (context.mounted) {
        _shellScaffoldKey.currentState?.closeDrawer();
      }
    }
  }

  void _showAddDialog(BuildContext context) {
    M3EDialog.show(context, dialog: const M3ESurface(child: FicAddDialog()));
  }

  @override
  Widget build(BuildContext context) {
    return ShellDrawerScope(
      openDrawer: _openDrawer,
      child: AutoTabsScaffold(
        scaffoldKey: _shellScaffoldKey,
        extendBody: true,
        routes: [
          DashboardRoute(),
          LibraryRoute(),
          const SettingsRoute(),
          const TrashRoute(),
          const MilestonesRoute(),
          const ShelvesRoute(),
        ],
        drawer: ShellDrawer(onLucky: () => _showLucky(context)),
        bottomNavigationBuilder: (context, tabsRouter) {
          return ShellBottomBar(
            currentIndex: tabsRouter.activeIndex,
            onSelect: (index) {
              if (index == libraryIndex && tabsRouter.activeIndex == libraryIndex) {
                requestLibrarySearchFocus();
                return;
              }
              tabsRouter.setActiveIndex(index);
            },
            onAdd: () => _showAddDialog(context),
          );
        },
      ),
    );
  }
}
