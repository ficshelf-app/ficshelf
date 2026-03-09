import 'package:auto_route/auto_route.dart';
import 'package:ficshelf/components/add_dialog.dart';
import 'package:ficshelf/components/custom/custom_bottom_nav.dart';
import 'package:ficshelf/components/custom/more_nav_sheet.dart';
import 'package:ficshelf/database/fics_dao.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/router.gr.dart';
import 'package:flutter/material.dart';

@RoutePage()
class LayoutScreen extends StatelessWidget {
  const LayoutScreen({super.key});

  Future<void> _showMoreSheet(BuildContext context, TabsRouter tabsRouter) async {
    await showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      showDragHandle: false,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        final db = getIt<FicsDao>();
        var isLuckyLoading = false;

        Future<void> selectTab(int index) async {
          Navigator.of(sheetContext).pop();
          await Future<void>.delayed(.zero);
          if (context.mounted) {
            tabsRouter.setActiveIndex(index);
          }
        }

        Future<void> pushRoute(PageRouteInfo route) async {
          Navigator.of(sheetContext).pop();
          await Future<void>.delayed(.zero);
          if (context.mounted) {
            context.router.push(route);
          }
        }

        return StatefulBuilder(
          builder: (context, setState) {
            Future<void> openLucky() async {
              if (isLuckyLoading) return;
              setState(() => isLuckyLoading = true);
              try {
                final fic = await db.getRandomUnread();
                if (!sheetContext.mounted) return;

                Navigator.of(sheetContext).pop();
                await Future<void>.delayed(.zero);

                if (!context.mounted) return;
                if (fic == null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('No unread fics to discover! Add some to get started.'),
                      behavior: .floating,
                    ),
                  );
                } else {
                  context.router.push(DetailsRoute(ficId: fic.id));
                }
              } finally {
                if (sheetContext.mounted) {
                  setState(() => isLuckyLoading = false);
                }
              }
            }

            return MoreNavSheet(
              isSettingsSelected: tabsRouter.activeIndex == 2,
              isLuckyLoading: isLuckyLoading,
              onLuckyTap: openLucky,
              onMilestonesTap: () => pushRoute(const MilestonesRoute()),
              onSettingsTap: () => selectTab(2),
              onShelvesTap: () => pushRoute(const ShelfManagementRoute()),
              onDeletedTap: () => pushRoute(const DeletedRoute()),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return AutoTabsScaffold(
      extendBody: true,
      routes: [DashboardRoute(), LibraryRoute(), const SettingsRoute()],
      bottomNavigationBuilder: (_, tabsRouter) {
        return CustomBottomNav(
          currentIndex: tabsRouter.activeIndex,
          onTap: tabsRouter.setActiveIndex,
          onMoreTap: () => _showMoreSheet(context, tabsRouter),
          onAdd: () {
            showDialog(
              context: context,
              builder: (BuildContext context) {
                return const FicAddDialog();
              },
            );
          },
        );
      },
    );
  }
}
