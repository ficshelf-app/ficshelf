import 'package:auto_route/auto_route.dart';
import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/utils/user_message.dart';
import 'package:ficshelf/core/widgets/app_state_view.dart';
import 'package:ficshelf/core/widgets/domain/fic_list_item.dart';
import 'package:ficshelf/core/widgets/shell_drawer.dart';
import 'package:ficshelf/features/trash/use_trash_controller.dart';
import 'package:ficshelf/features/trash/widgets/trash_summary.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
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
      body: controller.deletedSnapshot.hasError
          ? AppStateView(
              icon: M3EIcons.error_outline_rounded,
              iconColor: M3ETheme.of(context).colorScheme.error,
              title: "Couldn't load the trash",
              message: userMessage(controller.deletedSnapshot.error),
              action: M3EButton.icon(
                onPressed: controller.onRetry,
                icon: const Icon(M3EIcons.refresh_rounded),
                label: const Text('Try again'),
              ),
            )
          : controller.deletedSnapshot.connectionState == .waiting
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
          : CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: TrashSummary(
                    count: controller.fics.length,
                    onRestoreAll: controller.onRestoreAll,
                    onClearAll: controller.onClearAll,
                  ),
                ),
                M3EList.sliver(
                  itemCount: controller.fics.length,
                  colorBuilder: (_) => M3ETheme.of(context).colorScheme.surfaceContainerLow,
                  innerRadius: AppRadius.cornerJoin,
                  margin: .fromLTRB(
                    AppSpacing.sm,
                    0,
                    AppSpacing.sm,
                    AppChrome.shellScrollClearance(context),
                  ),
                  padding: const .symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.xs),
                  onTap: (index) => controller.onOpenFic(controller.fics[index]),
                  semanticLabelBuilder: (index) => controller.fics[index].title,
                  itemBuilder: (context, index) =>
                      _item(context, controller, controller.fics[index]),
                ),
              ],
            ),
    );
  }
}

M3EListItem _item(BuildContext context, TrashControllerState controller, Fic fic) {
  final scheme = M3ETheme.of(context).colorScheme;

  return buildFicListItem(
    fic,
    trailing: Row(
      mainAxisSize: .min,
      children: [
        M3EIconButton(
          icon: const Icon(M3EIcons.restore_from_trash),
          tooltip: 'Restore',
          onPressed: () => controller.onRestore(fic),
          variant: .tonal,
        ),
        M3EMenu.entries(
          position: .bottomEnd,
          anchorBuilder: (context, open) => M3EIconButton(
            icon: const Icon(M3EIcons.more_vert),
            tooltip: 'More actions',
            variant: .standard,
            onPressed: open,
          ),
          entries: const [
            M3EMenuEntry(
              label: 'Delete permanently',
              trailing: Icon(M3EIcons.delete_forever),
              value: 'delete',
            ),
          ],
          onSelected: (_) => controller.onPermanentDelete(fic),
        ),
      ],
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
