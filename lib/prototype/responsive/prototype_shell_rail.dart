// PROTOTYPE: persistent shell rail for medium+ windows. Mirrors ShellDrawer's rail.
import 'package:auto_route/auto_route.dart';
import 'package:ficshelf/core/navigation/shell_navigation.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/widgets/book_add_icon.dart';
import 'package:ficshelf/prototype/responsive/responsive.dart';
import 'package:material_3_expressive/components/navigation_rail/components/m3e_rail_item_button.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class PrototypeShellRail extends StatelessWidget {
  const new({required this.onAdd, required this.onLucky, super.key});

  final VoidCallback onAdd;
  final VoidCallback onLucky;

  @override
  Widget build(BuildContext context) {
    final router = context.router;
    final activeRoute = router.topRoute.name;
    final expanded = windowClassOf(context) == .large;

    return SafeArea(
      right: false,
      child: M3ENavigationRail(
        scrollable: false,
        type: expanded ? .alwaysExpand : .alwaysCollapse,
        expandedWidth: 240,
        selectedIndex: ShellDestinations.drawer.indexWhere((d) => d.name == activeRoute),
        onDestinationSelected: (index) =>
            router.goToShellDestination(ShellDestinations.drawer[index].route()),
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
              M3ERailItemButton(
                icon: const Icon(M3EIcons.casino),
                label: 'Feeling lucky',
                expanded: expanded,
                labelBehavior: .alwaysShow,
                isSelected: false,
                onPressed: onLucky,
              ),
              M3ERailItemButton(
                icon: Icon(ShellDestinations.settings.icon),
                label: ShellDestinations.settings.label,
                expanded: expanded,
                labelBehavior: .alwaysShow,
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
