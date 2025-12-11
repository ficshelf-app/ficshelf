import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:fic_tracker/screens/fic/add_dialog.dart';
import 'package:fic_tracker/screens/dashboard/dashboard_screen.dart';
import 'package:fic_tracker/screens/fic/list_screen.dart';
import 'package:fic_tracker/screens/settings_screen.dart';

class MainLayout extends HookWidget {
  const MainLayout({super.key});

  @override
  Widget build(BuildContext context) {
    final selectedIndex = useState(0);

    final widgetOptions = [
      const DashboardScreen(),
      const FicListScreen(),
      const SettingsScreen(),
    ];

    void onItemTapped(int index) {
      selectedIndex.value = index;
    }

    return Scaffold(
      body: IndexedStack(index: selectedIndex.value, children: widgetOptions),
      floatingActionButton: FloatingActionButton(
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
        items: const <BottomNavigationBarItem>[
          BottomNavigationBarItem(
            icon: Icon(Icons.dashboard),
            label: 'Dashboard',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.collections_bookmark),
            label: 'All Fics',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.settings),
            label: 'Settings',
          ),
        ],
        currentIndex: selectedIndex.value,
        onTap: onItemTapped,
      ),
    );
  }
}
