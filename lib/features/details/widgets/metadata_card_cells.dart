import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class MetadataHeroStat extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const MetadataHeroStat({super.key, required this.label, required this.value, required this.icon});

  @override
  Widget build(BuildContext context) {
    final theme = M3ETheme.of(context);
    final scheme = theme.colorScheme;

    return M3ECard(
      variant: .filled,
      color: scheme.surfaceContainerLow,
      borderRadius: M3EShapes.radiusLarge,
      child: Row(
        children: [
          Container(
            padding: const .all(AppSpacing.sm),
            decoration: BoxDecoration(
              color: scheme.tertiaryContainer.alphaPercent(45),
              borderRadius: BorderRadius.circular(M3EShapes.full),
            ),
            child: Icon(icon, color: scheme.tertiary, size: 18),
          ),
          const SizedBox(width: AppSpacing.md),
          Column(
            crossAxisAlignment: .start,
            children: [
              Text(
                label,
                style: theme.typeScale.labelMedium.copyWith(
                  color: scheme.onSurfaceVariant,
                  fontWeight: .w600,
                ),
              ),
              const SizedBox(height: AppSpacing.xxs),
              Text(value, style: theme.typeScale.titleMedium.copyWith(fontWeight: .w800)),
            ],
          ).expanded(),
        ],
      ).paddingAll(AppSpacing.md),
    );
  }
}

class MetadataStatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const MetadataStatCard({super.key, required this.label, required this.value, required this.icon});

  @override
  Widget build(BuildContext context) {
    final theme = M3ETheme.of(context);
    final scheme = theme.colorScheme;

    return M3ECard(
      variant: .filled,
      color: scheme.surfaceContainerLow,
      borderRadius: M3EShapes.radiusLarge,
      child: Column(
        crossAxisAlignment: .start,
        children: [
          Icon(icon, size: 18, color: scheme.onSurfaceVariant),
          const SizedBox(height: AppSpacing.sm),
          Text(
            label,
            style: theme.typeScale.labelMedium.copyWith(
              color: scheme.onSurfaceVariant,
              fontWeight: .w600,
            ),
          ),
          const SizedBox(height: AppSpacing.xxs),
          FittedBox(
            fit: .scaleDown,
            alignment: .centerLeft,
            child: Text(value, style: theme.typeScale.titleLarge.copyWith(fontWeight: .w800)),
          ),
        ],
      ).paddingAll(AppSpacing.md),
    );
  }
}

class MetadataDateCard extends StatelessWidget {
  final String label;
  final String value;
  final bool isWide;

  const MetadataDateCard({
    super.key,
    required this.label,
    required this.value,
    this.isWide = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = M3ETheme.of(context);
    final scheme = theme.colorScheme;

    return M3ECard(
      variant: .filled,
      color: scheme.surfaceContainerLow,
      borderRadius: M3EShapes.radiusLarge,
      child: Column(
        crossAxisAlignment: .start,
        children: [
          Text(
            label,
            style: theme.typeScale.labelMedium.copyWith(
              color: scheme.onSurfaceVariant,
              fontWeight: .w600,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(value, style: theme.typeScale.titleMedium.copyWith(fontWeight: .w700)),
        ],
      ).paddingAll(AppSpacing.md),
    );
  }
}
