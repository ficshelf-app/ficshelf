import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class ShelvesSummary extends StatelessWidget {
  final int count;
  final VoidCallback onAdd;

  const ShelvesSummary({super.key, required this.count, required this.onAdd});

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
            color: scheme.secondaryContainer,
            padding: const .all(AppSpacing.xl),
            child: Column(
              crossAxisAlignment: .start,
              spacing: AppSpacing.lg,
              children: [
                Column(
                  crossAxisAlignment: .start,
                  spacing: AppSpacing.xs,
                  children: [
                    Text(
                      '$count',
                      style: typeScale.displayLarge.copyWith(
                        fontWeight: .w800,
                        height: 1,
                        color: scheme.onSecondaryContainer,
                      ),
                    ),
                    Text(
                      count == 1 ? 'shelf' : 'shelves',
                      style: typeScale.titleLarge.copyWith(
                        fontWeight: .w600,
                        color: scheme.onSecondaryContainer,
                      ),
                    ),
                  ],
                ),
                M3EButton.icon(
                  onPressed: onAdd,
                  icon: const Icon(M3EIcons.add),
                  label: const Text('New shelf'),
                  decoration: M3EButtonDecoration(
                    backgroundColor: WidgetStateProperty.all(scheme.secondary),
                    foregroundColor: WidgetStateProperty.all(scheme.onSecondary),
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            top: -24,
            right: -24,
            child: M3EShapeContainer(
              kind: M3EShapeKind.flower,
              width: 120,
              height: 120,
              color: scheme.secondary,
              child: Padding(
                padding: const .only(top: 18, right: 16),
                child: Center(
                  child: Icon(
                    Icons.collections_bookmark_rounded,
                    size: 40,
                    color: scheme.onSecondary,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
