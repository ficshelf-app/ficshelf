import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:fic_tracker/screens/add_fic_modal_content.dart';
import 'package:fic_tracker/screens/dashboard_screen.dart';
import 'package:fic_tracker/screens/fic_list_screen.dart';
import 'package:fic_tracker/screens/settings_screen.dart';

class MainLayout extends HookWidget {
  const MainLayout({super.key});

  @override
  Widget build(BuildContext context) {
    final selectedIndex = useState(0);

    final List<Widget> widgetOptions = <Widget>[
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
              return const AddFicModalContent();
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
