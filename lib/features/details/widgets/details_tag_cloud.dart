import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/widgets/custom_shimmer.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class DetailsTagCloud extends HookWidget {
  final bool isLoading;
  final List<String> tags;
  final void Function(String tag) onTagTapped;

  const DetailsTagCloud({
    super.key,
    required this.isLoading,
    required this.tags,
    required this.onTagTapped,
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
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              CustomShimmer(height: 32, width: 70, radius: AppRadius.sm),
              CustomShimmer(height: 32, width: 110, radius: AppRadius.sm),
              CustomShimmer(height: 32, width: 85, radius: AppRadius.sm),
              CustomShimmer(height: 32, width: 95, radius: AppRadius.sm),
            ],
          ),
        ],
      );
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
        const SizedBox(height: AppSpacing.md),
        AnimatedSize(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeInOut,
          alignment: Alignment.topLeft,
          child: Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final tag in visibleTags)
                M3EChip(
                  type: .assist,
                  elevated: true,
                  label: tag,
                  onPressed: () => onTagTapped(tag),
                ),
              if (hasOverflow)
                M3EChip(
                  type: .assist,
                  elevated: true,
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
    );
  }
}
