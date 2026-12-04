import 'package:auto_route/auto_route.dart';
import 'package:ficshelf/core/navigation/library_search_focus.dart';
import 'package:ficshelf/core/navigation/shell_navigation.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/utils/responsive.dart';
import 'package:ficshelf/core/widgets/book_add_icon.dart';
import 'package:ficshelf/router.gr.dart';
import 'package:material_3_expressive/components/navigation_rail/components/m3e_rail_item_button.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class ShellRail extends StatelessWidget {
  const new({required this.onAdd, required this.onLucky, super.key});

  final VoidCallback onAdd;
  final VoidCallback onLucky;

  @override
  Widget build(BuildContext context) {
    final router = context.router;
    final activeRoute = router.topRoute.name;
    final expanded = windowClassOf(context) == .large;

    Widget trailingAction({
      required IconData icon,
      required String label,
      required bool isSelected,
      required VoidCallback onPressed,
    }) {
      final item = M3ERailItemButton(
        icon: Icon(icon),
        label: label,
        expanded: expanded,
        short: !expanded,
        labelBehavior: expanded ? .alwaysShow : .alwaysHide,
        isSelected: isSelected,
        onPressed: onPressed,
      );
      return expanded ? item : Tooltip(message: label, child: item);
    }

    return SafeArea(
      right: false,
      child: M3ENavigationRail(
        showDivider: true,
        type: expanded ? .alwaysExpand : .alwaysCollapse,
        expandedWidth: 240,
        selectedIndex: ShellDestinations.drawer.indexWhere((d) => d.name == activeRoute),
        onDestinationSelected: (index) {
          final destination = ShellDestinations.drawer[index];
          if (destination == ShellDestinations.library && activeRoute == LibraryRoute.name) {
            requestLibrarySearchFocus();
            return;
          }
          router.goToShellDestination(destination.route());
        },
        fab: M3ENavigationRailFabSlot(
          icon: const BookAddIcon(size: 24),
          label: 'Add fic',
          tooltip: 'Add fic',
          onPressed: onAdd,
        ),
        trailing: Padding(
          padding: const .only(bottom: AppSpacing.sm),
          child: Column(
            mainAxisSize: .min,
            spacing: AppSpacing.xs,
            children: [
              trailingAction(
                icon: M3EIcons.casino,
                label: 'Feeling lucky',
                isSelected: false,
                onPressed: onLucky,
              ),
              trailingAction(
                icon: ShellDestinations.settings.icon,
                label: ShellDestinations.settings.label,
                isSelected: activeRoute == ShellDestinations.settings.name,
                onPressed: () => router.goToShellDestination(ShellDestinations.settings.route()),
              ),
            ],
          ),
        ),
        sections: [
          M3ENavigationRailSection(
            destinations: [
              for (final destination in ShellDestinations.drawer)
                M3ENavigationRailDestination(
                  icon: Icon(destination.icon),
                  label: destination.label,
                ),
            ],
          ),
        ],
      ),
    );
  }
}
