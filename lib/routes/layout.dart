import 'package:ficshelf/components/add_dialog.dart';
import 'package:ficshelf/components/modern_bottom_nav.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class Layout extends StatelessWidget {
  final StatefulNavigationShell navigationShell;

  const Layout({super.key, required this.navigationShell});

  @override
  Widget build(BuildContext context) {
    void onItemTapped(int index) {
      if (index != navigationShell.currentIndex) {
        FocusScope.of(context).unfocus();
        navigationShell.goBranch(index, initialLocation: index == navigationShell.currentIndex);
      }
    }

    return Scaffold(
      extendBody: true,
      body: navigationShell,
      bottomNavigationBar: ModernBottomNav(
        currentIndex: navigationShell.currentIndex,
        onTap: onItemTapped,
        onAdd: () {
          showDialog(
            context: context,
            builder: (BuildContext context) {
              return const FicAddDialog();
            },
          );
        },
      ),
    );
  }
}
