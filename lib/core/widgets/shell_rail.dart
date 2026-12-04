import 'package:auto_route/auto_route.dart';
import 'package:ficshelf/core/navigation/shell_navigation.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/utils/responsive.dart';
import 'package:ficshelf/core/widgets/book_add_icon.dart';
import 'package:material_3_expressive/components/navigation_rail/components/m3e_rail_item_button.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class ShellRail extends StatelessWidget {
  const new({
    required this.onSelect,
    required this.onLucky,
    this.onAdd,
    this.inDrawer = false,
    super.key,
  });

  final ValueChanged<ShellDestination> onSelect;
  final VoidCallback onLucky;
  final VoidCallback? onAdd;
  final bool inDrawer;

  @override
  Widget build(BuildContext context) {
    final activeRoute = context.router.topRoute.name;
    final expanded = inDrawer || windowClassOf(context) == .large;
    final onAdd = this.onAdd;

    return M3ENavigationRail(
      scrollable: !inDrawer,
      showDivider: !inDrawer,
      type: expanded ? .alwaysExpand : .alwaysCollapse,
      expandedWidth: inDrawer ? null : 240,
      selectedIndex: ShellDestinations.drawer.indexWhere((d) => d.name == activeRoute),
      onDestinationSelected: (index) => onSelect(ShellDestinations.drawer[index]),
      fab: onAdd == null
          ? null
          : M3ENavigationRailFabSlot(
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
            _RailAction(
              icon: M3EIcons.casino,
              label: 'Feeling lucky',
              expanded: expanded,
              isSelected: false,
              onPressed: onLucky,
            ),
            _RailAction(
              icon: ShellDestinations.settings.icon,
              label: ShellDestinations.settings.label,
              expanded: expanded,
              isSelected: activeRoute == ShellDestinations.settings.name,
              onPressed: () => onSelect(ShellDestinations.settings),
            ),
          ],
        ),
      ),
      sections: [
        M3ENavigationRailSection(
          destinations: [
            for (final destination in ShellDestinations.drawer)
              M3ENavigationRailDestination(icon: Icon(destination.icon), label: destination.label),
          ],
        ),
      ],
    );
  }
}

class _RailAction extends StatelessWidget {
  const new({
    required this.icon,
    required this.label,
    required this.expanded,
    required this.isSelected,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final bool expanded;
  final bool isSelected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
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
}
