import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/widgets/custom_shimmer.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

enum TagCloudVariant { unified, categorized }

class DetailsTagCloud extends HookWidget {
  final bool isLoading;
  final List<String> tags;
  final void Function(String tag) onTagTapped;
  final TagCloudVariant variant;

  const DetailsTagCloud({
    super.key,
    required this.isLoading,
    required this.tags,
    required this.onTagTapped,
    this.variant = TagCloudVariant.categorized,
  });

  @override
  Widget build(BuildContext context) {
    final theme = M3ETheme.of(context);
    final scheme = theme.colorScheme;
    final typeScale = theme.typeScale;
    final isExpanded = useState(false);

    if (isLoading) {
      return Column(
        crossAxisAlignment: .start,
        spacing: AppSpacing.sm,
        children: [
          Text('Tags', style: typeScale.titleMedium.copyWith(fontWeight: FontWeight.bold)),
          const Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              CustomShimmer(height: 32, width: 70, radius: AppRadius.sm),
              CustomShimmer(height: 32, width: 110, radius: AppRadius.sm),
              CustomShimmer(height: 32, width: 85, radius: AppRadius.sm),
              CustomShimmer(height: 32, width: 95, radius: AppRadius.sm),
            ],
          ),
        ],
      ).paddingHorizontal(AppSpacing.md);
    }

    if (tags.isEmpty) return const SizedBox.shrink();

    final maxInitial = 8;
    final hasOverflow = tags.length > maxInitial;
    final visibleTags = (hasOverflow && !isExpanded.value) ? tags.take(maxInitial).toList() : tags;

    return Column(
      crossAxisAlignment: .start,
      children: [
        Row(
          children: [
            Text(
              'Tags',
              style: typeScale.titleMedium.copyWith(
                fontWeight: FontWeight.bold,
                color: scheme.onSurface,
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            Text(
              '(${tags.length})',
              style: typeScale.bodySmall.copyWith(
                color: scheme.onSurfaceVariant,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        AnimatedSize(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeInOut,
          alignment: Alignment.topLeft,
          child: Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              for (final tag in visibleTags) _buildTagChip(context, theme, scheme, tag),
              if (hasOverflow)
                M3EChip(
                  type: .assist,
                  label: isExpanded.value ? 'Show less' : '+${tags.length - maxInitial} more',
                  leading: Icon(
                    isExpanded.value ? M3EIcons.expand_less_rounded : M3EIcons.expand_more_rounded,
                    size: 14,
                  ),
                  onPressed: () => isExpanded.value = !isExpanded.value,
                ),
            ],
          ),
        ),
      ],
    ).paddingHorizontal(AppSpacing.md);
  }

  Widget _buildTagChip(
    BuildContext context,
    M3EThemeData theme,
    M3EColorScheme scheme,
    String tag,
  ) {
    final isRelationship =
        tag.contains('/') ||
        tag.contains('&') ||
        tag == 'F/M' ||
        tag == 'M/M' ||
        tag == 'F/F' ||
        tag == 'Gen' ||
        tag == 'Multi';

    if (variant == TagCloudVariant.categorized && isRelationship) {
      return M3ETheme(
        data: theme.copyWith(
          colorScheme: scheme.copyWith(
            secondaryContainer: scheme.tertiaryContainer.alphaPercent(65),
            onSecondaryContainer: scheme.onTertiaryContainer,
            primary: scheme.tertiary,
          ),
        ),
        child: M3EChip(
          type: M3EChipType.filter,
          selected: true,
          leading: const Icon(M3EIcons.favorite_rounded, size: 14),
          label: tag,
          onPressed: () => onTagTapped(tag),
        ),
      );
    }

    return M3EChip(type: .assist, label: tag, onPressed: () => onTagTapped(tag));
  }
}
