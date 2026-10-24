import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:drift/drift.dart' as drift;
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/database/fics_dao.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/utils/error_reporter.dart';
import 'package:ficshelf/core/network/dto/read_status.dart';
import 'package:ficshelf/core/widgets/custom_shimmer.dart';
import 'package:ficshelf/features/details/widgets/details_chapter_progress.dart';
import 'package:ficshelf/core/widgets/domain/read_progress_control.dart';
import 'package:ficshelf/core/widgets/fields/star_rating_form_field.dart';
import 'package:ficshelf/core/widgets/m3e_surfaces.dart';
import 'package:ficshelf/injector.dart';
import 'package:intl/intl.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class DetailsReadingHub extends StatelessWidget {
  final bool isLoading;
  final Fic? fic;
  final Future<void> Function(int rating) onRatingChanged;

  const DetailsReadingHub({
    super.key,
    required this.isLoading,
    required this.fic,
    required this.onRatingChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = M3ETheme.of(context);
    final scheme = theme.colorScheme;
    final typeScale = theme.typeScale;

    if (isLoading) {
      return const CustomShimmer(height: 160, width: .infinity, radius: AppRadius.lg);
    }

    final fic = this.fic;
    if (fic == null) return const SizedBox.shrink();

    final status = fic.readStatus;
    final isFinished = status == ReadStatus.finished;
    final inProgress = status == ReadStatus.reading || status == ReadStatus.abandoned;
    final hasTake = (fic.rating ?? 0) > 0 || (fic.review?.trim().isNotEmpty ?? false);

    final isBare = status == ReadStatus.unread && !hasTake;

    final surface = switch (status) {
      ReadStatus.reading => scheme.primaryContainer,
      ReadStatus.finished => Color.alphaBlend(
        scheme.success.alphaPercent(28),
        scheme.surfaceContainerHigh,
      ),
      _ when isBare => Colors.transparent,
      _ => scheme.surfaceContainerLow,
    };
    final foreground = status == ReadStatus.reading ? scheme.onPrimaryContainer : scheme.onSurface;

    final onSuccess = Color.lerp(scheme.success, scheme.surface, 0.8)!;
    final statusMenu = _StatusMenu(fic: fic, color: foreground);

    M3EButton pill({
      required IconData icon,
      required String label,
      required VoidCallback onPressed,
      required Color color,
      required Color onColor,
    }) => M3EButton.icon(
      onPressed: onPressed,
      icon: Icon(icon),
      label: Text(label),
      decoration: M3EButtonDecoration(
        backgroundColor: WidgetStateProperty.all(color),
        foregroundColor: WidgetStateProperty.all(onColor),
      ),
    );

    Widget headline(String text, List<Widget> actions) => Row(
      spacing: AppSpacing.sm,
      children: [
        Text(
          text,
          maxLines: 1,
          overflow: .ellipsis,
          style: typeScale.headlineMedium.copyWith(fontWeight: .w800, color: foreground),
        ).expanded(),
        ...actions,
      ],
    );

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(color: surface, borderRadius: .circular(AppRadius.xl)),
      padding: .all(isBare ? 0 : AppSpacing.lg),
      child: AnimatedSize(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
        alignment: .topCenter,
        child: Column(
          crossAxisAlignment: .stretch,
          spacing: AppSpacing.lg,
          children: [
            if (inProgress)
              DetailsChapterProgress(
                fic: fic,
                foreground: foreground,
                trailing: Row(
                  spacing: AppSpacing.sm,
                  children: [
                    if (status == ReadStatus.reading)
                      pill(
                        icon: M3EIcons.check_rounded,
                        label: 'Mark finished',
                        onPressed: () => changeReadStatus(context, fic, ReadStatus.finished.value),
                        color: scheme.primary,
                        onColor: scheme.onPrimary,
                      ),
                    statusMenu,
                  ],
                ),
              )
            else if (isFinished)
              headline('Finished', [
                pill(
                  icon: M3EIcons.calendar_today,
                  label: fic.finishedAt == null
                      ? 'Set date'
                      : DateFormat.yMMMd().format(fic.finishedAt!.toLocal()),
                  onPressed: () => _pickFinishedDate(context, fic),
                  color: scheme.success,
                  onColor: onSuccess,
                ),
                statusMenu,
              ])
            else
              Row(
                spacing: AppSpacing.sm,
                children: [
                  pill(
                    icon: M3EIcons.play_arrow_rounded,
                    label: 'Start reading',
                    onPressed: () => changeReadStatus(context, fic, ReadStatus.reading.value),
                    color: scheme.primary,
                    onColor: scheme.onPrimary,
                  ).expanded(),
                  statusMenu,
                ],
              ),
            if (isFinished || hasTake)
              Column(
                crossAxisAlignment: .start,
                spacing: AppSpacing.sm,
                children: [
                  StarRatingFormField(
                    size: 32,
                    color: scheme.warning,
                    value: fic.rating ?? 0,
                    onChanged: onRatingChanged,
                  ),
                  _Review(
                    review: fic.review,
                    foreground: foreground,
                    onTap: () => _openReviewEditor(context, fic),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickFinishedDate(BuildContext context, Fic fic) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: fic.finishedAt?.toLocal() ?? now,
      firstDate: DateTime(2000),
      lastDate: now,
    );
    if (picked != null) await getIt<FicsDao>().updateFinishedAt(fic.id, picked.toUtc());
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

class _StatusMenu extends StatelessWidget {
  final Fic fic;
  final Color color;

  const _StatusMenu({required this.fic, required this.color});

  @override
  Widget build(BuildContext context) {
    return M3EMenu.entries(
      position: .bottomEnd,
      anchorBuilder: (context, open) => M3EIconButton(
        icon: Icon(M3EIcons.more_vert, color: color),
        tooltip: 'Change reading status',
        variant: .standard,
        onPressed: open,
      ),
      entries: [
        for (final (status, icon) in _options)
          if (status != fic.readStatus)
            M3EMenuEntry(
              label: 'Mark as ${status.label.toLowerCase()}',
              trailing: Icon(icon),
              value: status,
            ),
      ],
      onSelected: (status) => changeReadStatus(context, fic, (status as ReadStatus).value),
    );
  }

  static const _options = [
    (ReadStatus.unread, M3EIcons.autorenew_rounded),
    (ReadStatus.reading, M3EIcons.play_arrow_rounded),
    (ReadStatus.finished, M3EIcons.check_rounded),
    (ReadStatus.abandoned, Icons.block_rounded),
  ];
}

class _Review extends StatelessWidget {
  final String? review;
  final Color foreground;
  final VoidCallback onTap;

  static const _lineHeight = 24.0;

  const _Review({required this.review, required this.foreground, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final typeScale = M3ETheme.of(context).typeScale;
    final bodyStyle = typeScale.bodyMedium.copyWith(
      height: _lineHeight / typeScale.bodyMedium.fontSize!,
    );
    Widget lineIcon(IconData icon) => SizedBox(
      height: _lineHeight,
      child: Icon(icon, size: 20, color: foreground.alphaPercent(70)),
    );
    final text = review?.trim();
    final hasReview = text != null && text.isNotEmpty;

    if (!hasReview) {
      return Align(
        alignment: .centerLeft,
        child: M3EButton.icon(
          onPressed: onTap,
          icon: const Icon(M3EIcons.edit_note_rounded),
          label: const Text('Write a review'),
          size: M3EButtonSize.sm,
          decoration: M3EButtonDecoration(
            backgroundColor: WidgetStateProperty.all(foreground.alphaPercent(14)),
            foregroundColor: WidgetStateProperty.all(foreground),
          ),
        ),
      );
    }

    return InkWell(
      onTap: onTap,
      borderRadius: .circular(AppRadius.md),
      child: Padding(
        padding: const .symmetric(vertical: AppSpacing.xs),
        child: Row(
          crossAxisAlignment: .start,
          spacing: AppSpacing.sm,
          children: [
            lineIcon(M3EIcons.format_quote_rounded),
            Text(
              text,
              style: bodyStyle.copyWith(color: foreground),
              maxLines: 4,
              overflow: .ellipsis,
            ).expanded(),
            lineIcon(M3EIcons.edit_rounded),
          ],
        ),
      ),
    );
  }
}
