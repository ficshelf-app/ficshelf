import 'package:auto_route/auto_route.dart';
import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/widgets/app_state_view.dart';
import 'package:ficshelf/core/widgets/domain/fic_list_item.dart';
import 'package:ficshelf/core/widgets/shell_drawer.dart';
import 'package:ficshelf/features/trash/use_trash_controller.dart';
import 'package:ficshelf/features/trash/widgets/trash_summary.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:intl/intl.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

@RoutePage()
class TrashScreen extends HookWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = useTrashController();

    return Scaffold(
      appBar: const M3EAppBar.top(leading: ShellDrawerButton(), title: Text('Trash')),
      body: controller.deletedSnapshot.connectionState == .waiting
          ? const M3ELoadingIndicator().toCenter()
          : controller.fics.isEmpty
          ? const AppStateView(
              icon: M3EIcons.restore_from_trash_rounded,
              title: 'Trash is empty',
              message:
                  'Deleted fics will appear here until you restore them or clear them permanently.',
            ).paddingLTRB(
              AppSpacing.xl,
              AppSpacing.xl,
              AppSpacing.xl,
              AppChrome.shellScrollClearance(context),
            )
          : SingleChildScrollView(
              padding: .only(bottom: AppChrome.shellScrollClearance(context)),
              child: Column(
                crossAxisAlignment: .stretch,
                children: [
                  TrashSummary(
                    count: controller.fics.length,
                    onRestoreAll: controller.onRestoreAll,
                    onClearAll: controller.onClearAll,
                  ),
                  M3EList(
                    itemCount: controller.fics.length,
                    colorBuilder: (_) => M3ETheme.of(context).colorScheme.surfaceContainerLow,
                    innerRadius: AppRadius.cornerJoin,
                    margin: const .symmetric(horizontal: AppSpacing.sm),
                    padding: const .symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.xs),
                    semanticLabelBuilder: (index) => controller.fics[index].title,
                    itemBuilder: (context, index) =>
                        _item(context, controller, controller.fics[index]),
                  ),
                ],
              ),
            ),
    );
  }
}

final _wordCountFormat = NumberFormat.compact();

M3EListItem _item(BuildContext context, TrashControllerState controller, Fic fic) {
  final scheme = M3ETheme.of(context).colorScheme;

  return buildFicListItem(
    fic,
    supportingText:
        'by ${fic.author} · ${_wordCountFormat.format(fic.words)} words · ${fic.readStatus.label}',
    trailing: M3EIconButton(
      icon: const Icon(M3EIcons.restore_from_trash),
      tooltip: 'Restore',
      onPressed: () => controller.onRestore(fic),
      variant: .tonal,
    ),
    swipe: M3EListItemSwipe(
      mode: .reveal,
      edge: .end,
      trailing: [
        M3EListSwipeAction(
          icon: const Icon(M3EIcons.delete_forever),
          backgroundColor: scheme.error,
          foregroundColor: scheme.onError,
          onPressed: () => controller.onPermanentDelete(fic),
        ),
      ],
    ),
  );
}
