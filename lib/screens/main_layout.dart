import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:ficshelf/screens/fic/add_dialog.dart';
import 'package:go_router/go_router.dart';

class MainLayout extends HookWidget {
  final StatefulNavigationShell navigationShell;

  const MainLayout({super.key, required this.navigationShell});

  @override
  Widget build(BuildContext context) {
    void onItemTapped(int index) {
      if (index != navigationShell.currentIndex) {
        navigationShell.goBranch(index, initialLocation: index == navigationShell.currentIndex);
      }
    }

    return Scaffold(
      body: navigationShell,
      floatingActionButton: navigationShell.currentIndex == 2
          ? null
          : FloatingActionButton(
              onPressed: () {
                showDialog(
                  context: context,
                  builder: (BuildContext context) {
                    return const FicAddDialog();
                  },
                );
              },
              child: const Icon(Icons.add),
            ),
      bottomNavigationBar: BottomNavigationBar(
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.dashboard), label: 'Dashboard'),
          BottomNavigationBarItem(icon: Icon(Icons.collections_bookmark), label: 'All Fics'),
          BottomNavigationBarItem(icon: Icon(Icons.settings), label: 'Settings'),
        ],
        currentIndex: navigationShell.currentIndex,
        onTap: onItemTapped,
      ),
    );
  }
}
