import 'package:auto_route/auto_route.dart';
import 'package:ficshelf/components/add_dialog.dart';
import 'package:ficshelf/components/custom/custom_bottom_nav.dart';
import 'package:ficshelf/router.gr.dart';
import 'package:flutter/material.dart';

@RoutePage()
class LayoutScreen extends StatelessWidget {
  const LayoutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AutoTabsScaffold(
      extendBody: true,
      routes: [DashboardRoute(), FicLibraryRoute(), const SettingsRoute()],
      bottomNavigationBuilder: (_, tabsRouter) {
        return CustomBottomNav(
          currentIndex: tabsRouter.activeIndex,
          onTap: tabsRouter.setActiveIndex,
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
