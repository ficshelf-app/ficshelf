import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/widgets/book_add_icon.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

/// Shell bottom chrome: an expressive floating [M3EToolbar] with the three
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
    final activeIndex = currentIndex >= 0 ? currentIndex : null;

    return SizedBox(
      height: AppChrome.toolbarHeight,
      child: Align(
        alignment: .bottomCenter,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            const Spacer(),
            // Active state is app-managed (not toolbar selection mode) so
            // re-tapping the active tab still fires [onSelect] — the library
            // tab uses that to focus its search field.
            M3EToolbar(
              elevation: M3EElevation.level2,
              labelMode: .selectedIcon,
              screenOffset: 0,
              actions: [
                M3EToolbarAction(
                  icon: M3EIcons.dashboard,
                  label: 'Dashboard',
                  active: activeIndex == 0,
                  onPressed: () => onSelect(0),
                ),
                M3EToolbarAction(
                  icon: M3EIcons.collections_bookmark,
                  label: 'Library',
                  active: activeIndex == 1,
                  onPressed: () => onSelect(1),
                ),
                M3EToolbarAction(
                  icon: M3EIcons.settings,
                  label: 'Settings',
                  active: activeIndex == 2,
                  onPressed: () => onSelect(2),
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
