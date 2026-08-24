import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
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
    return Container(
      decoration: BoxDecoration(
        color: context.surfaceContainerLow,
        borderRadius: .circular(AppRadius.lg),
        border: Border.all(color: context.outline.alphaPercent(10)),
      ),
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: context.error.alphaPercent(10),
                  borderRadius: .circular(AppRadius.md),
                ),
                child: Icon(Icons.delete_sweep_rounded, color: context.error).toCenter(),
              ),
              const SizedBox(width: AppSpacing.md),
              Column(
                crossAxisAlignment: .start,
                children: [
                  Text('Batch Actions', style: context.titleMedium?.copyWith(fontWeight: .w700)),
                  Text(
                    '$count deleted ${count == 1 ? 'fic' : 'fics'}',
                    style: context.bodySmall?.copyWith(color: context.onSurfaceVariant),
                  ),
                ],
              ).expanded(),
            ],
          ).paddingOnly(bottom: AppSpacing.lg),
          Row(
            children: [
              FilledButton.icon(
                onPressed: onRestoreAll,
                icon: const Icon(Icons.settings_backup_restore_rounded),
                label: const Text('Restore All'),
                style: FilledButton.styleFrom(
                  shape: RoundedRectangleBorder(
                    borderRadius: .circular(AppRadius.md),
                    side: BorderSide(color: context.outline.alphaPercent(10)),
                  ),
                ),
              ).expanded(),
              const SizedBox(width: AppSpacing.sm),
              FilledButton.icon(
                onPressed: onClearAll,
                style: FilledButton.styleFrom(
                  backgroundColor: context.error,
                  foregroundColor: context.onError,
                  shape: RoundedRectangleBorder(
                    borderRadius: .circular(AppRadius.md),
                    side: BorderSide(color: context.outline.alphaPercent(10)),
                  ),
                ),
                icon: const Icon(Icons.delete_sweep_rounded),
                label: const Text('Clear All'),
              ).expanded(),
            ],
          ),
        ],
      ).paddingAll(AppSpacing.lg),
    );
  }
}
