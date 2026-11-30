import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/widgets/app_section_header.dart';
import 'package:ficshelf/core/widgets/custom_shimmer.dart';
import 'package:ficshelf/core/widgets/pairing_chip.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class DetailsTagCloud extends HookWidget {
  const new({
    required this.isLoading,
    required this.tags,
    required this.pairings,
    required this.onTagTapped,
    super.key,
  });
  final bool isLoading;
  final List<String> tags;
  final List<String> pairings;
  final void Function(String tag) onTagTapped;

  @override
  Widget build(BuildContext context) {
    final isExpanded = useState(false);

    if (isLoading) {
      return Column(
        crossAxisAlignment: .start,
        spacing: AppSpacing.sm,
        children: [
          const AppSectionHeader(title: 'Tags'),
          const Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              CustomShimmer(height: 32, width: 70, radius: AppRadius.sm),
              CustomShimmer(height: 32, width: 110, radius: AppRadius.sm),
              CustomShimmer(height: 32, width: 85, radius: AppRadius.sm),
              CustomShimmer(height: 32, width: 95, radius: AppRadius.sm),
            ],
          ).paddingHorizontal(AppSpacing.lg),
        ],
      );
    }

    final labels = [...pairings, ...tags];
    if (labels.isEmpty) return const SizedBox.shrink();

    const maxInitial = 8;
    final hasOverflow = labels.length > maxInitial;
    final visibleLabels = (hasOverflow && !isExpanded.value)
        ? labels.take(maxInitial).toList()
        : labels;

    return Column(
      crossAxisAlignment: .start,
      children: [
        AppSectionHeader(title: 'Tags', count: labels.length),
        AnimatedSize(
          duration: AppMotion.medium,
          curve: Curves.easeInOut,
          alignment: Alignment.topLeft,
          child: Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final label in visibleLabels)
                if (pairings.contains(label))
                  PairingChip(label: label, onPressed: () => onTagTapped(label))
                else
                  M3EChip(elevated: true, label: label, onPressed: () => onTagTapped(label)),
              if (hasOverflow)
                M3EChip(
                  elevated: true,
                  label: isExpanded.value ? 'Show less' : '+${labels.length - maxInitial} more',
                  leading: Icon(
                    isExpanded.value ? M3EIcons.expand_less_rounded : M3EIcons.expand_more_rounded,
                    size: AppIconSize.sm,
                  ),
                  onPressed: () => isExpanded.value = !isExpanded.value,
                ),
            ],
          ),
        ).paddingHorizontal(AppSpacing.lg),
      ],
    );
  }
}
