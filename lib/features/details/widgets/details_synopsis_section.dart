import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/widgets/custom_shimmer.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class DetailsSynopsisSection extends HookWidget {
  final bool isLoading;
  final Fic? fic;
  final bool boxed;

  const DetailsSynopsisSection({
    super.key,
    required this.isLoading,
    required this.fic,
    this.boxed = false,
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
          Text('Synopsis', style: typeScale.titleMedium.copyWith(fontWeight: FontWeight.bold)),
          const CustomShimmer(height: 14, width: .infinity),
          const CustomShimmer(height: 14, width: .infinity),
          const CustomShimmer(height: 14, width: 220),
        ],
      ).paddingHorizontal(AppSpacing.md);
    }

    final description = fic?.description?.trim();
    if (description == null || description.isEmpty) {
      return const SizedBox.shrink();
    }

    final textStyle = typeScale.bodyMedium.copyWith(height: 1.55, color: scheme.onSurfaceVariant);

    return LayoutBuilder(
      builder: (context, constraints) {
        final horizontalPadding = AppSpacing.md * 2 + (boxed ? AppSpacing.md * 2 : 0);
        final availableWidth = (constraints.maxWidth - horizontalPadding).clamp(
          0.0,
          double.infinity,
        );

        final textPainter = TextPainter(
          text: TextSpan(text: description, style: textStyle),
          maxLines: 4,
          textDirection: Directionality.of(context),
        )..layout(maxWidth: availableWidth);

        final isOverflowing = textPainter.didExceedMaxLines;

        final textWidget = AnimatedSize(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeInOut,
          alignment: Alignment.topCenter,
          child: Text(
            description,
            maxLines: isExpanded.value ? null : 4,
            overflow: isExpanded.value ? TextOverflow.visible : TextOverflow.ellipsis,
            style: textStyle,
          ),
        );

        final content = Column(
          crossAxisAlignment: .start,
          children: [
            Row(
              mainAxisAlignment: .spaceBetween,
              children: [
                Text(
                  'Synopsis',
                  style: typeScale.titleMedium.copyWith(
                    fontWeight: FontWeight.bold,
                    color: scheme.onSurface,
                  ),
                ),
                if (isOverflowing)
                  M3EButton(
                    style: M3EButtonStyle.text,
                    size: M3EButtonSize.xs,
                    onPressed: () => isExpanded.value = !isExpanded.value,
                    child: Row(
                      mainAxisSize: .min,
                      children: [
                        Text(isExpanded.value ? 'Show Less' : 'Read More'),
                        const SizedBox(width: AppSpacing.xxs),
                        Icon(
                          isExpanded.value
                              ? M3EIcons.expand_less_rounded
                              : M3EIcons.expand_more_rounded,
                          size: 16,
                        ),
                      ],
                    ),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            textWidget,
          ],
        );

        if (boxed) {
          return M3ECard(
            variant: .filled,
            color: scheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            child: content.paddingAll(AppSpacing.md),
          ).paddingHorizontal(AppSpacing.md);
        }

        return content.paddingHorizontal(AppSpacing.md);
      },
    );
  }
}
