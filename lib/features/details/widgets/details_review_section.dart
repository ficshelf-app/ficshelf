import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/widgets/app_section.dart';
import 'package:ficshelf/core/widgets/app_section_header.dart';
import 'package:ficshelf/core/widgets/custom_shimmer.dart';
import 'package:ficshelf/core/widgets/fields/star_rating_form_field.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class DetailsReviewSection extends StatelessWidget {
  final bool isLoading;
  final Fic? fic;
  final Future<void> Function(int rating) onRatingChanged;

  const DetailsReviewSection({
    super.key,
    required this.isLoading,
    required this.fic,
    required this.onRatingChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = M3ETheme.of(context);
    final scheme = theme.colorScheme;

    return AppSection(
      header: const AppSectionHeader(title: "Review", subtitle: "Your thoughts"),
      child: M3ECard(
        variant: .filled,
        color: scheme.surfaceContainerLow,
        borderRadius: M3EShapes.radiusLarge,
        child: Column(
          crossAxisAlignment: .stretch,
          children: [
            if (isLoading)
              const CustomShimmer(height: 40, width: .infinity)
            else
              StarRatingFormField(
                value: fic?.rating ?? 0,
                onChanged: (v) => onRatingChanged(v),
              ).toCenter(),
            const SizedBox(height: 12),
            if (isLoading)
              const CustomShimmer(height: 14, width: 100).toCenter()
            else
              Text(
                fic?.review?.isNotEmpty == true ? fic!.review! : "No review yet.",
                textAlign: .center,
                style: theme.typeScale.bodyMedium.copyWith(
                  fontStyle: fic?.review?.isNotEmpty == true ? null : FontStyle.italic,
                  color: scheme.onSurfaceVariant,
                ),
              ),
          ],
        ).paddingAll(12),
      ).paddingHorizontal(AppSpacing.sm),
    );
  }
}
