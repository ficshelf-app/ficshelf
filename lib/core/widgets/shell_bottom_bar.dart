import 'package:auto_route/auto_route.dart';
import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/navigation/shell_navigation.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/widgets/book_add_icon.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

/// Shell bottom chrome: an expressive floating [M3EToolbar] with the three
/// primary destinations next to an inline [M3EFab] for adding a fic.
class ShellBottomBar extends StatelessWidget {
  const new({required this.onSelect, required this.onAdd, super.key});

  final ValueChanged<ShellDestination> onSelect;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final activeRoute = context.router.topRoute.name;

    return SizedBox(
      height: AppChrome.toolbarHeight,
      child: Align(
        alignment: .bottomCenter,
        child: Row(
          mainAxisAlignment: .end,
          children: [
            const Spacer(),
            // Active state is app-managed (not toolbar selection mode) so
            // re-tapping the active tab still fires [onSelect] — the library
            // tab uses that to focus its search field.
            M3EToolbar(
              elevation: M3EElevation.level2,
              labelMode: .selectedIcon,
              actions: [
                for (final destination in ShellDestinations.bottomBar)
                  M3EToolbarAction(
                    icon: destination.icon,
                    label: destination.label,
                    active: destination.name == activeRoute,
                    onPressed: () => onSelect(destination),
                  ),
              ],
            ),
            const Spacer(),
            // M3EFab defaults to `medium` (80dp), which is nearly the full
            // height of the toolbar pill and visually swamps it. `regular`
            // (56dp) is the Material baseline and keeps the FAB subordinate to
            // the bar. Matches `LibraryScrollToTopFab`'s smaller secondary FAB.
            M3EFab(icon: const BookAddIcon(size: 28), size: .regular, onPressed: onAdd),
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
