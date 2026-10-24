import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/widgets/sealed_header.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class TrashSummary extends StatelessWidget {
  const new({required this.count, required this.onRestoreAll, required this.onClearAll, super.key});
  final int count;
  final VoidCallback onRestoreAll;
  final VoidCallback onClearAll;

  @override
  Widget build(BuildContext context) {
    final theme = M3ETheme.of(context);
    final scheme = theme.colorScheme;
    final typeScale = theme.typeScale;

    return SealedHeader(
      color: scheme.tertiaryContainer,
      sealTop: -28,
      sealRight: -14,
      seal: M3EShapeContainer(
        kind: M3EShapeKind.ghostish,
        width: 100,
        height: 132,
        color: scheme.tertiary,
        child: Padding(
          padding: const .only(top: 12, right: 4),
          child: Center(
            child: Icon(M3EIcons.delete_outline_rounded, size: 40, color: scheme.onTertiary),
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: .start,
        spacing: AppSpacing.xl,
        children: [
          Column(
            crossAxisAlignment: .start,
            spacing: AppSpacing.xs,
            children: [
              Transform.translate(
                offset: const Offset(-4, 0),
                child: Text(
                  '$count',
                  style: typeScale.displayLarge.copyWith(
                    fontWeight: .w700,
                    height: 1,
                    color: scheme.onTertiaryContainer,
                  ),
                ),
              ),
              Text(
                count == 1 ? 'fic in the trash' : 'fics in the trash',
                style: typeScale.titleLarge.copyWith(
                  fontWeight: .w700,
                  color: scheme.onTertiaryContainer,
                ),
              ),
              Text(
                'Restore what you want back, or swipe a fic left to delete it permanently.',
                style: typeScale.bodyMedium.copyWith(color: scheme.onTertiaryContainer),
              ),
            ],
          ),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              M3EButton.icon(
                onPressed: onRestoreAll,
                icon: const Icon(M3EIcons.settings_backup_restore_rounded),
                label: const Text('Restore all'),
                decoration: M3EButtonDecoration(
                  backgroundColor: WidgetStateProperty.all(scheme.tertiary),
                  foregroundColor: WidgetStateProperty.all(scheme.onTertiary),
                ),
              ),
              M3EButton.icon(
                style: M3EButtonStyle.tonal,
                onPressed: onClearAll,
                icon: const Icon(M3EIcons.delete_sweep_rounded),
                label: const Text('Clear all'),
                decoration: M3EButtonDecoration(
                  backgroundColor: WidgetStateProperty.all(
                    scheme.onTertiaryContainer.alphaPercent(12),
                  ),
                  foregroundColor: WidgetStateProperty.all(scheme.error),
                ),
              ),
            ],
          ),
        ],
      ),
    ).paddingLTRB(AppSpacing.sm, AppSpacing.xs, AppSpacing.sm, AppSpacing.lg);
  }
}
