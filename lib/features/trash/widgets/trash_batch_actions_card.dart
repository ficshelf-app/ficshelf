import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class TrashBatchActionsCard extends StatelessWidget {
  final int count;
  final VoidCallback onRestoreAll;
  final VoidCallback onClearAll;

  const TrashBatchActionsCard({
    super.key,
    required this.count,
    required this.onRestoreAll,
    required this.onClearAll,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = M3ETheme.of(context).colorScheme;
    final typeScale = M3ETheme.of(context).typeScale;

    return M3ECard(
      variant: M3ECardVariant.outlined,
      borderRadius: BorderRadius.circular(M3EShapes.large),
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: scheme.error.alphaPercent(10),
                  borderRadius: .circular(M3EShapes.medium),
                ),
                child: Icon(Icons.delete_sweep_rounded, color: scheme.error).toCenter(),
              ),
              const SizedBox(width: AppSpacing.md),
              Column(
                crossAxisAlignment: .start,
                children: [
                  Text('Batch Actions', style: typeScale.titleMedium.copyWith(fontWeight: .w700)),
                  Text(
                    '$count deleted ${count == 1 ? 'fic' : 'fics'}',
                    style: typeScale.bodySmall.copyWith(color: scheme.onSurfaceVariant),
                  ),
                ],
              ).expanded(),
            ],
          ).paddingOnly(bottom: AppSpacing.lg),
          Row(
            children: [
              M3EButton.icon(
                onPressed: onRestoreAll,
                icon: const Icon(Icons.settings_backup_restore_rounded),
                label: const Text('Restore All'),
              ).expanded(),
              const SizedBox(width: AppSpacing.sm),
              M3EButton.icon(
                onPressed: onClearAll,
                icon: const Icon(Icons.delete_sweep_rounded),
                label: const Text('Clear All'),
                decoration: M3EButtonDecoration(
                  backgroundColor: WidgetStateProperty.all(scheme.error),
                  foregroundColor: WidgetStateProperty.all(scheme.onError),
                ),
              ).expanded(),
            ],
          ),
        ],
      ).paddingAll(AppSpacing.lg),
    );
  }
}
