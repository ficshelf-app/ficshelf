import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:drift/drift.dart' as drift;
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/database/fics_dao.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/utils/error_reporter.dart';
import 'package:ficshelf/core/widgets/custom_shimmer.dart';
import 'package:ficshelf/core/widgets/domain/read_progress_control.dart';
import 'package:ficshelf/core/widgets/fields/star_rating_form_field.dart';
import 'package:ficshelf/core/widgets/m3e_surfaces.dart';
import 'package:ficshelf/injector.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class DetailsReadingHub extends StatelessWidget {
  final bool isLoading;
  final Fic? fic;
  final Future<void> Function(int rating) onRatingChanged;
  final bool isFlat;

  const DetailsReadingHub({
    super.key,
    required this.isLoading,
    required this.fic,
    required this.onRatingChanged,
    this.isFlat = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = M3ETheme.of(context);
    final scheme = theme.colorScheme;
    final typeScale = theme.typeScale;

    if (isLoading) {
      return const CustomShimmer(
        height: 160,
        width: .infinity,
        radius: AppRadius.lg,
      ).paddingHorizontal(AppSpacing.md);
    }

    if (fic == null) return const SizedBox.shrink();

    final content = Column(
      crossAxisAlignment: .stretch,
      children: [
        Row(
          mainAxisAlignment: .spaceBetween,
          children: [
            Row(
              children: [
                Icon(M3EIcons.bookmark_rounded, size: 20, color: scheme.primary),
                const SizedBox(width: AppSpacing.xs),
                Text(
                  'Reading Progress',
                  style: typeScale.titleMedium.copyWith(
                    fontWeight: FontWeight.bold,
                    color: scheme.onSurface,
                  ),
                ),
              ],
            ),
            if (fic!.readChapter != null && (fic!.chapters ?? 0) > 0)
              Text(
                '${((fic!.readChapter! / fic!.chapters!) * 100).round()}% completed',
                style: typeScale.labelSmall.copyWith(
                  color: scheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        ReadProgressControl(fic: fic!),
        const SizedBox(height: AppSpacing.lg),
        Row(
          mainAxisAlignment: .spaceBetween,
          children: [
            Text(
              'Your Rating',
              style: typeScale.labelMedium.copyWith(
                fontWeight: FontWeight.w600,
                color: scheme.onSurfaceVariant,
              ),
            ),
            StarRatingFormField(size: 24, value: fic!.rating ?? 0, onChanged: onRatingChanged),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        _ReviewBlock(
          review: fic!.review,
          onTap: () => _openReviewEditor(context, fic!),
          scheme: scheme,
          typeScale: typeScale,
        ),
      ],
    );

    if (isFlat) {
      return content.paddingHorizontal(AppSpacing.md);
    }

    return M3ECard(
      variant: .filled,
      color: scheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: content.paddingSymmetric(horizontal: AppSpacing.xs, vertical: AppSpacing.sm),
    ).paddingHorizontal(AppSpacing.md);
  }

  Future<void> _openReviewEditor(BuildContext context, Fic fic) async {
    final textController = TextEditingController(text: fic.review ?? '');

    await showM3EModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) {
        final theme = M3ETheme.of(sheetContext);
        final scheme = theme.colorScheme;
        final typeScale = theme.typeScale;

        return Padding(
          padding: const .fromLTRB(AppSpacing.lg, AppSpacing.sm, AppSpacing.lg, AppSpacing.lg),
          child: Column(
            mainAxisSize: .min,
            crossAxisAlignment: .stretch,
            children: [
              Text(
                'Personal Review & Notes',
                style: typeScale.titleLarge.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Write your thoughts, memorable quotes, or reading notes.',
                style: typeScale.bodySmall.copyWith(color: scheme.onSurfaceVariant),
              ),
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: textController,
                maxLines: 5,
                autofocus: true,
                decoration: InputDecoration(
                  hintText: 'What did you think of this fic?',
                  filled: true,
                  fillColor: scheme.surfaceContainerHighest.alphaPercent(40),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                mainAxisAlignment: .end,
                spacing: AppSpacing.sm,
                children: [
                  M3EButton(
                    style: M3EButtonStyle.text,
                    size: M3EButtonSize.sm,
                    onPressed: () => Navigator.of(sheetContext).pop(),
                    child: const Text('Cancel'),
                  ),
                  M3EButton(
                    style: M3EButtonStyle.filled,
                    size: M3EButtonSize.sm,
                    onPressed: () async {
                      final updatedText = textController.text.trim();
                      try {
                        final db = getIt<FicsDao>();
                        await db.updateFic(
                          FicsCompanion(
                            id: drift.Value(fic.id),
                            review: drift.Value(updatedText.isEmpty ? null : updatedText),
                          ),
                        );
                      } catch (e, st) {
                        if (context.mounted) {
                          getIt<ErrorReporter>().handle(
                            e,
                            st,
                            context: context,
                            message: 'Could not save review',
                          );
                        }
                      }
                      if (sheetContext.mounted) {
                        Navigator.of(sheetContext).pop();
                      }
                    },
                    child: const Text('Save Note'),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ReviewBlock extends StatelessWidget {
  final String? review;
  final VoidCallback onTap;
  final M3EColorScheme scheme;
  final M3ETypeScale typeScale;

  const _ReviewBlock({
    required this.review,
    required this.onTap,
    required this.scheme,
    required this.typeScale,
  });

  @override
  Widget build(BuildContext context) {
    final hasReview = review != null && review!.trim().isNotEmpty;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xs + 2),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHighest.alphaPercent(40),
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Icon(
              hasReview ? M3EIcons.format_quote_rounded : M3EIcons.edit_note_rounded,
              size: 20,
              color: scheme.onSurfaceVariant,
            ),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: Text(
                hasReview ? review! : 'Tap to add your review...',
                style: typeScale.bodySmall.copyWith(
                  fontStyle: hasReview ? FontStyle.normal : FontStyle.italic,
                  color: hasReview ? scheme.onSurface : scheme.onSurfaceVariant,
                ),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
