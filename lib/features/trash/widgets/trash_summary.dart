import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class TrashSummary extends StatelessWidget {
  final int count;
  final VoidCallback onRestoreAll;
  final VoidCallback onClearAll;

  const TrashSummary({
    super.key,
    required this.count,
    required this.onRestoreAll,
    required this.onClearAll,
  });

  @override
  Widget build(BuildContext context) {
    final theme = M3ETheme.of(context);
    final scheme = theme.colorScheme;
    final typeScale = theme.typeScale;

    return ClipRRect(
      borderRadius: .circular(AppRadius.xl + 8),
      child: Stack(
        children: [
          Container(
            width: double.infinity,
            color: scheme.tertiaryContainer,
            padding: const .fromLTRB(AppSpacing.xl, AppSpacing.xl, AppSpacing.xl, AppSpacing.xl),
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
                          fontWeight: .w800,
                          height: 1,
                          color: scheme.onTertiaryContainer,
                        ),
                      ),
                    ),
                    Text(
                      count == 1 ? 'fic in the trash' : 'fics in the trash',
                      style: typeScale.titleLarge.copyWith(
                        fontWeight: .w600,
                        color: scheme.onTertiaryContainer,
                      ),
                    ),
                    Text(
                      'Restore what you want back. Clearing is permanent.',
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
                      icon: const Icon(Icons.settings_backup_restore_rounded),
                      label: const Text('Restore all'),
                      decoration: M3EButtonDecoration(
                        backgroundColor: WidgetStateProperty.all(scheme.tertiary),
                        foregroundColor: WidgetStateProperty.all(scheme.onTertiary),
                      ),
                    ),
                    M3EButton.icon(
                      style: M3EButtonStyle.tonal,
                      onPressed: onClearAll,
                      icon: const Icon(Icons.delete_sweep_rounded),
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
          ),
          Positioned(
            top: -28,
            right: -20,
            child: M3EShapeContainer(
              kind: M3EShapeKind.ghostish,
              width: 132,
              height: 132,
              color: scheme.tertiary,
              child: Padding(
                padding: const .only(top: 12, right: 20),
                child: Center(
                  child: Icon(Icons.delete_outline_rounded, size: 40, color: scheme.onTertiary),
                ),
              ),
            ),
          ),
        ],
      ),
    ).paddingLTRB(AppSpacing.sm, AppSpacing.xs, AppSpacing.sm, AppSpacing.lg);
  }
}
