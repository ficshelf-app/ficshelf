import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:drift/drift.dart' as drift;
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/database/fics_dao.dart';
import 'package:ficshelf/core/model/read_status.dart';
import 'package:ficshelf/core/utils/button_colors.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/utils/error_reporter.dart';
import 'package:ficshelf/core/utils/scheme_colors.dart';
import 'package:ficshelf/core/widgets/custom_shimmer.dart';
import 'package:ficshelf/core/widgets/discard_guard.dart';
import 'package:ficshelf/core/widgets/domain/change_read_status.dart';
import 'package:ficshelf/core/widgets/fields/star_rating_form_field.dart';
import 'package:ficshelf/core/widgets/m3e_surfaces.dart';
import 'package:ficshelf/core/widgets/sheet_chrome.dart';
import 'package:ficshelf/features/details/widgets/details_chapter_progress.dart';
import 'package:ficshelf/injector.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:intl/intl.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class DetailsReadingHub extends StatelessWidget {
  const new({required this.isLoading, required this.fic, required this.onRatingChanged, super.key});
  final bool isLoading;
  final Fic? fic;
  final Future<void> Function(int rating) onRatingChanged;

  @override
  Widget build(BuildContext context) {
    final theme = M3ETheme.of(context);
    final scheme = theme.colorScheme;
    final typeScale = theme.typeScale;

    if (isLoading) {
      return const CustomShimmer(height: 160, width: .infinity, radius: AppRadius.xl);
    }

    final fic = this.fic;
    if (fic == null) return const SizedBox.shrink();

    final status = fic.readStatus;
    final isFinished = status == ReadStatus.finished;
    final inProgress = status == ReadStatus.reading || status == ReadStatus.abandoned;
    final hasTake = (fic.rating ?? 0) > 0 || (fic.review?.trim().isNotEmpty ?? false);

    final isBare = status == ReadStatus.unread && !hasTake;

    final surface = isBare ? Colors.transparent : scheme.readStatusSurface(status);
    final foreground = scheme.readStatusForeground(status);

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
      decoration: buttonColors(color, onColor),
    );

    Widget headline(String text, List<Widget> actions) => Row(
      spacing: AppSpacing.sm,
      children: [
        Text(
          text,
          maxLines: 1,
          overflow: .ellipsis,
          style: typeScale.headlineMedium.copyWith(fontWeight: .w700, color: foreground),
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
                      M3ESplitButton<ReadStatus>(
                        items: null,
                        label: 'Mark finished',
                        leadingIcon: M3EIcons.check_rounded,
                        trailingTooltip: 'Change reading status',
                        onPressed: () => changeReadStatus(context, fic, ReadStatus.finished),
                        m3eMenuBuilder: (_) => _StatusMenu.entriesExcept(const {
                          ReadStatus.reading,
                          ReadStatus.finished,
                        }),
                        onSelected: (status) => changeReadStatus(context, fic, status),
                      )
                    else ...[
                      pill(
                        icon: M3EIcons.play_arrow_rounded,
                        label: 'Continue reading',
                        onPressed: () => changeReadStatus(context, fic, ReadStatus.reading),
                        color: scheme.primary,
                        onColor: scheme.onPrimary,
                      ),
                      statusMenu,
                    ],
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
                  color: scheme.success.alphaPercent(26),
                  onColor: foreground,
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
                    onPressed: () => changeReadStatus(context, fic, ReadStatus.reading),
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
                  StarRatingFormField(value: fic.rating ?? 0, onChanged: onRatingChanged),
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
    final picked = await M3EDatePicker.show(
      context,
      initialDate: fic.finishedAt?.toLocal() ?? now,
      firstDate: DateTime(2000),
      lastDate: now,
    );
    if (picked != null) await getIt<FicsDao>().updateFinishedAt(fic.id, picked.toUtc());
  }

  Future<void> _openReviewEditor(BuildContext context, Fic fic) {
    return showM3EModalBottomSheet<void>(
      context: context,
      enableDrag: false,
      builder: (_) => _ReviewSheet(fic: fic),
    );
  }
}

class _ReviewSheet extends HookWidget {
  const new({required this.fic});
  final Fic fic;

  @override
  Widget build(BuildContext context) {
    final textController = useTextEditingController(text: fic.review ?? '');
    useListenable(textController);
    final isSaving = useState(false);

    Future<void> save() async {
      final updatedText = textController.text.trim();
      isSaving.value = true;
      try {
        await getIt<FicsDao>().updateFic(
          FicsCompanion(
            id: drift.Value(fic.id),
            review: drift.Value(updatedText.isEmpty ? null : updatedText),
          ),
        );
        if (context.mounted) Navigator.of(context).pop();
      } catch (e, st) {
        getIt<ErrorReporter>().handle(
          e,
          st,
          context: context.mounted ? context : null,
          message: "Couldn't save review. Try again",
        );
        if (context.mounted) isSaving.value = false;
      }
    }

    return DiscardGuard(
      isDirty: textController.text.trim() != (fic.review ?? '').trim(),
      child: Column(
        mainAxisSize: .min,
        crossAxisAlignment: .stretch,
        children: [
          const SheetTitle('Review & notes'),
          M3ETextFormField(
            controller: textController,
            label: 'Review',
            placeholder: 'What did you think of this fic?',
            minLines: 3,
            maxLines: 5,
            autofocus: true,
          ).paddingLTRB(AppSpacing.lg, 0, AppSpacing.lg, AppSpacing.lg),
          SheetActionBar(
            secondary: M3EButton(
              style: .text,
              size: .md,
              onPressed: isSaving.value ? null : () => Navigator.of(context).maybePop(),
              child: const Text('Cancel'),
            ),
            primary: M3EButton(
              size: .md,
              onPressed: isSaving.value ? null : save,
              child: const Text('Save note'),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusMenu extends StatelessWidget {
  const new({required this.fic, required this.color});
  final Fic fic;
  final Color color;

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
      entries: entriesExcept({fic.readStatus}),
      onSelected: (status) => changeReadStatus(context, fic, status! as ReadStatus),
    );
  }

  static List<M3EMenuEntry> entriesExcept(Set<ReadStatus> excluded) => [
    for (final (status, icon) in _options)
      if (!excluded.contains(status))
        M3EMenuEntry(
          label: 'Mark as ${status.label.toLowerCase()}',
          trailing: Icon(icon),
          value: status,
        ),
  ];

  static const List<(ReadStatus, IconData)> _options = [
    (ReadStatus.unread, M3EIcons.autorenew_rounded),
    (ReadStatus.reading, M3EIcons.play_arrow_rounded),
    (ReadStatus.finished, M3EIcons.check_rounded),
    (ReadStatus.abandoned, M3EIcons.block_rounded),
  ];
}

class _Review extends StatelessWidget {
  const new({required this.review, required this.foreground, required this.onTap});
  final String? review;
  final Color foreground;
  final VoidCallback onTap;

  static const _lineHeight = 24.0;

  @override
  Widget build(BuildContext context) {
    final typeScale = M3ETheme.of(context).typeScale;
    final bodyStyle = typeScale.bodyMedium.copyWith(
      height: _lineHeight / typeScale.bodyMedium.fontSize!,
    );
    Widget lineIcon(IconData icon) => SizedBox(
      height: _lineHeight,
      child: Icon(icon, size: AppIconSize.md, color: foreground.alphaPercent(70)),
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
          decoration: buttonColors(foreground.alphaPercent(14), foreground),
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
