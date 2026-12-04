import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/navigation/fic_pane_scope.dart';
import 'package:ficshelf/core/widgets/app_state_view.dart';
import 'package:ficshelf/features/details/details_screen.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

/// List pane on the left, the selected fic's Details on the right.
class LibraryListDetail extends HookWidget {
  const new({required this.list, super.key});

  final Widget list;

  @override
  Widget build(BuildContext context) {
    final selected = useState<Fic?>(null);
    final onSelect = useCallback((Fic fic) => selected.value = fic, [selected]);
    final onClose = useCallback(() => selected.value = null, [selected]);
    final scheme = M3ETheme.of(context).colorScheme;
    return LayoutBuilder(
      builder: (context, constraints) {
        final listWidth = (constraints.maxWidth * 0.38).clamp(336.0, 460.0);
        return Row(
          children: [
            SizedBox(
              width: listWidth,
              child: FicPaneScope(
                selectedFicId: selected.value?.id,
                onSelect: onSelect,
                child: list,
              ),
            ),
            VerticalDivider(width: 1, thickness: 1, color: scheme.outlineVariant.alphaPercent(40)),
            Expanded(
              child: ColoredBox(
                color: scheme.surfaceContainerLow,
                child: switch (selected.value) {
                  final fic? => DetailsScreen(
                    key: ValueKey(fic.id),
                    ficId: fic.id,
                    initialFic: fic,
                    onClose: onClose,
                  ),
                  null => const AppStateView(
                    icon: M3EIcons.menu_book,
                    title: 'Pick a fic',
                    message: 'Select a fic from the list to see its details here.',
                  ),
                },
              ),
            ),
          ],
        );
      },
    );
  }
}
