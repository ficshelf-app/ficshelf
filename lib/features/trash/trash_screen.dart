import 'package:auto_route/auto_route.dart';
import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/widgets/shell_drawer.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/widgets/app_state_view.dart';
import 'package:ficshelf/features/trash/use_trash_controller.dart';
import 'package:ficshelf/features/trash/widgets/trash_summary.dart';
import 'package:ficshelf/features/trash/widgets/trash_fic_tile.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

@RoutePage()
class TrashScreen extends HookWidget {
  const TrashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = useTrashController();

    return Scaffold(
      appBar: AppBar(leading: const ShellDrawerButton(), title: const Text('Trash')),
      body: controller.deletedSnapshot.connectionState == .waiting
          ? const M3EProgressIndicator.circular().toCenter()
          : controller.fics.isEmpty
          ? const AppStateView(
              icon: Icons.restore_from_trash_rounded,
              title: 'Trash is empty',
              message:
                  'Deleted fics will appear here until you restore them or clear them permanently.',
            ).paddingLTRB(
              AppSpacing.xl,
              AppSpacing.xl,
              AppSpacing.xl,
              MediaQuery.paddingOf(context).bottom + AppSpacing.xl,
            )
          : SingleChildScrollView(
              padding: .only(bottom: MediaQuery.paddingOf(context).bottom + AppSpacing.sm),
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
                    gap: AppSpacing.xxs,
                    color: M3ETheme.of(context).colorScheme.surfaceContainerLow,
                    margin: const .symmetric(horizontal: AppSpacing.sm),
                    padding: const .symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.xs),
                    semanticLabelBuilder: (index) => controller.fics[index].title,
                    itemBuilder: (context, index) => buildTrashFicItem(
                      context,
                      fic: controller.fics[index],
                      onRestore: () => controller.onRestore(controller.fics[index]),
                      onPermanentDelete: () => controller.onPermanentDelete(controller.fics[index]),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
