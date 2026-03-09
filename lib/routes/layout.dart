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
  static const dashboardIndex = 0;
  static const libraryIndex = 1;
  static const settingsIndex = 2;
  static const deletedIndex = 3;
  static const milestonesIndex = 4;
  static const shelvesIndex = 5;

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

        Future<void> selectHiddenTab(int index) async {
          Navigator.of(sheetContext).pop();
          await Future<void>.delayed(.zero);
          if (context.mounted) {
            tabsRouter.setActiveIndex(index);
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
              activeIndex: tabsRouter.activeIndex,
              isSettingsSelected: tabsRouter.activeIndex == settingsIndex,
              isLuckyLoading: isLuckyLoading,
              onLuckyTap: openLucky,
              onMilestonesTap: () => selectHiddenTab(milestonesIndex),
              onSettingsTap: () => selectTab(settingsIndex),
              onShelvesTap: () => selectHiddenTab(shelvesIndex),
              onDeletedTap: () => selectHiddenTab(deletedIndex),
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
      routes: [
        DashboardRoute(),
        LibraryRoute(),
        const SettingsRoute(),
        const DeletedRoute(),
        const MilestonesRoute(),
        const ShelfManagementRoute(),
        const AboutRoute(),
      ],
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
