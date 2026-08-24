import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/widgets/m3e_toolbar_ex/m3e_toolbars.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

/// Shell bottom chrome: an expressive floating [M3EToolbarEx] with the three
/// primary destinations next to an inline [M3EFab] for adding a fic.
class ShellBottomBar extends StatelessWidget {
  const ShellBottomBar({
    super.key,
    required this.currentIndex,
    required this.onSelect,
    required this.onAdd,
  });

  final int currentIndex;
  final ValueChanged<int> onSelect;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final activeIndex = currentIndex <= 2 ? currentIndex : null;

    return SizedBox(
      height: 64,
      child: Align(
        alignment: .bottomCenter,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            const Spacer(),
            M3EToolbarEx(
              elevation: M3EElevation.level2,
              activeIndex: activeIndex,
              activeIcons: true,
              onActiveIndexChanged: (index) {
                if (index != null) onSelect(index);
              },
              actions: [
                M3EToolbarExAction(
                  icon: M3EIcons.dashboard,
                  label: 'Dashboard',
                  onPressed: () => onSelect(0),
                ),
                M3EToolbarExAction(
                  icon: M3EIcons.collections_bookmark,
                  label: 'Library',
                  onPressed: () => onSelect(1),
                ),
                M3EToolbarExAction(
                  icon: M3EIcons.settings,
                  label: 'Settings',
                  onPressed: () => onSelect(2),
                ),
              ],
            ),
            const Spacer(),
            M3EFab(icon: const Icon(M3EIcons.add), onPressed: onAdd),
          ],
        ),
      ),
    ).paddingLTRB(
      AppSpacing.xl,
      0,
      AppSpacing.xl,
      MediaQuery.paddingOf(context).bottom + AppSpacing.md,
    );
  }
}
