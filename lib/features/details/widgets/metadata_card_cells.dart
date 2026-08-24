import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:material_ui/material_ui.dart';

class MetadataHeroStat extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const MetadataHeroStat({super.key, required this.label, required this.value, required this.icon});

  @override
  Widget build(BuildContext context) {
    final metadataTone = context.semanticColors.metadata;

    return Container(
      decoration: BoxDecoration(
        color: context.surface.alphaPercent(72),
        borderRadius: .circular(AppRadius.lg),
        border: Border.all(color: context.outline.alphaPercent(8)),
      ),
      child: Row(
        children: [
          Container(
            padding: const .all(AppSpacing.sm),
            decoration: BoxDecoration(
              color: metadataTone.container.alphaPercent(45),
              borderRadius: .circular(AppRadius.round),
            ),
            child: Icon(icon, color: metadataTone.color, size: 18),
          ),
          const SizedBox(width: AppSpacing.md),
          Column(
            crossAxisAlignment: .start,
            children: [
              Text(
                label,
                style: context.labelMedium?.copyWith(
                  color: context.onSurfaceVariant,
                  fontWeight: .w600,
                ),
              ),
              const SizedBox(height: AppSpacing.xxs),
              Text(value, style: context.titleMedium?.copyWith(fontWeight: .w800)),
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
    return Container(
      decoration: BoxDecoration(
        color: context.surface.alphaPercent(72),
        borderRadius: .circular(AppRadius.lg),
        border: Border.all(color: context.outline.alphaPercent(8)),
      ),
      child: Column(
        crossAxisAlignment: .start,
        children: [
          Icon(icon, size: 18, color: context.onSurfaceVariant),
          const SizedBox(height: AppSpacing.sm),
          Text(
            label,
            style: context.labelMedium?.copyWith(
              color: context.onSurfaceVariant,
              fontWeight: .w600,
            ),
          ),
          const SizedBox(height: AppSpacing.xxs),
          FittedBox(
            fit: .scaleDown,
            alignment: .centerLeft,
            child: Text(value, style: context.titleLarge?.copyWith(fontWeight: .w800)),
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
    return Container(
      decoration: BoxDecoration(
        color: context.surface.alphaPercent(72),
        borderRadius: .circular(AppRadius.lg),
        border: Border.all(color: context.outline.alphaPercent(8)),
      ),
      child: Column(
        crossAxisAlignment: .start,
        children: [
          Text(
            label,
            style: context.labelMedium?.copyWith(
              color: context.onSurfaceVariant,
              fontWeight: .w600,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(value, style: context.titleMedium?.copyWith(fontWeight: .w700)),
        ],
      ).paddingAll(AppSpacing.md),
    );
  }
}
