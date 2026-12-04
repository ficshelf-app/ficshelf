import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/domain/reading_actions.dart';
import 'package:ficshelf/core/model/read_status.dart';
import 'package:ficshelf/core/utils/button_colors.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/utils/scheme_colors.dart';
import 'package:ficshelf/core/widgets/custom_shimmer.dart';
import 'package:ficshelf/core/widgets/fields/star_rating_form_field.dart';
import 'package:ficshelf/core/widgets/m3e_surfaces.dart';
import 'package:ficshelf/features/details/widgets/details_chapter_progress.dart';
import 'package:ficshelf/features/details/widgets/review_sheet.dart';
import 'package:intl/intl.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class DetailsReadingHub extends StatelessWidget {
  const new({
    required this.isLoading,
    required this.fic,
    required this.onRatingChanged,
    required this.onFinishedDateChanged,
    required this.onReviewSaved,
    super.key,
  });
  final bool isLoading;
  final Fic? fic;
  final Future<void> Function(int rating) onRatingChanged;
  final Future<void> Function(DateTime finishedAt) onFinishedDateChanged;
  final Future<bool> Function(String review) onReviewSaved;

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const CustomShimmer(height: 160, width: .infinity, radius: AppRadius.xl);
    }

    final fic = this.fic;
    if (fic == null) return const SizedBox.shrink();

    final scheme = M3ETheme.of(context).colorScheme;
    final status = fic.readStatus;
    final isFinished = status == ReadStatus.finished;
    final hasTake = (fic.rating ?? 0) > 0 || (fic.review?.trim().isNotEmpty ?? false);
    final isBare = status == ReadStatus.unread && !hasTake;

    final surface = isBare ? Colors.transparent : scheme.readStatusSurface(status);
    final foreground = scheme.readStatusForeground(status);

    return AnimatedContainer(
      duration: AppMotion.medium,
      curve: AppMotion.curve,
      decoration: BoxDecoration(color: surface, borderRadius: .circular(AppRadius.xl)),
      padding: .all(isBare ? 0 : AppSpacing.lg),
      child: AnimatedSize(
        duration: AppMotion.medium,
        curve: AppMotion.curve,
        alignment: .topCenter,
        child: Column(
          crossAxisAlignment: .stretch,
          spacing: AppSpacing.lg,
          children: [
            switch (status) {
              ReadStatus.reading ||
              ReadStatus.abandoned => _InProgressBody(fic: fic, foreground: foreground),
              ReadStatus.finished => _FinishedBody(
                fic: fic,
                foreground: foreground,
                onDateChanged: onFinishedDateChanged,
              ),
              _ => _UnreadBody(fic: fic, foreground: foreground),
            },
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

  Future<void> _openReviewEditor(BuildContext context, Fic fic) {
    return showM3EModalBottomSheet<void>(
      context: context,
      enableDrag: false,
      builder: (_) => ReviewSheet(review: fic.review ?? '', onSave: onReviewSaved),
    );
  }
}

class _InProgressBody extends StatelessWidget {
  const new({required this.fic, required this.foreground});
  final Fic fic;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    final scheme = M3ETheme.of(context).colorScheme;

    return DetailsChapterProgress(
      fic: fic,
      foreground: foreground,
      trailing: Row(
        spacing: AppSpacing.sm,
        children: [
          if (fic.readStatus == ReadStatus.reading)
            M3ESplitButton<ReadStatus>(
              items: null,
              label: 'Mark finished',
              leadingIcon: M3EIcons.check_rounded,
              trailingTooltip: 'Change reading status',
              onPressed: () => changeReadStatus(context, fic, ReadStatus.finished),
              m3eMenuBuilder: (_) =>
                  _StatusMenu.entriesExcept(const {ReadStatus.reading, ReadStatus.finished}),
              onSelected: (status) => changeReadStatus(context, fic, status),
            )
          else ...[
            _Pill(
              icon: M3EIcons.play_arrow_rounded,
              label: 'Continue reading',
              onPressed: () => changeReadStatus(context, fic, ReadStatus.reading),
              color: scheme.primary,
              onColor: scheme.onPrimary,
            ),
            _StatusMenu(fic: fic, color: foreground),
          ],
        ],
      ),
    );
  }
}

class _FinishedBody extends StatelessWidget {
  const new({required this.fic, required this.foreground, required this.onDateChanged});
  final Fic fic;
  final Color foreground;
  final Future<void> Function(DateTime finishedAt) onDateChanged;

  @override
  Widget build(BuildContext context) {
    final theme = M3ETheme.of(context);
    final scheme = theme.colorScheme;
    final finishedAt = fic.finishedAt;

    return Row(
      spacing: AppSpacing.sm,
      children: [
        FittedBox(
          fit: .scaleDown,
          alignment: .centerLeft,
          child: Text(
            'Finished',
            maxLines: 1,
            style: theme.typeScale.headlineMedium.copyWith(fontWeight: .w700, color: foreground),
          ),
        ).expanded(),
        _Pill(
          icon: M3EIcons.calendar_today,
          label: finishedAt == null ? 'Set date' : DateFormat.yMMMd().format(finishedAt.toLocal()),
          onPressed: () => _pickFinishedDate(context),
          color: scheme.success.alphaPercent(26),
          onColor: foreground,
        ),
        _StatusMenu(fic: fic, color: foreground),
      ],
    );
  }

  Future<void> _pickFinishedDate(BuildContext context) async {
    final now = DateTime.now();
    final picked = await M3EDatePicker.show(
      context,
      initialDate: fic.finishedAt?.toLocal() ?? now,
      firstDate: DateTime(2000),
      lastDate: now,
    );
    if (picked != null) await onDateChanged(picked);
  }
}

class _UnreadBody extends StatelessWidget {
  const new({required this.fic, required this.foreground});
  final Fic fic;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    final scheme = M3ETheme.of(context).colorScheme;

    return Row(
      spacing: AppSpacing.sm,
      children: [
        _Pill(
          icon: M3EIcons.play_arrow_rounded,
          label: 'Start reading',
          onPressed: () => changeReadStatus(context, fic, ReadStatus.reading),
          color: scheme.primary,
          onColor: scheme.onPrimary,
        ).expanded(),
        _StatusMenu(fic: fic, color: foreground),
      ],
    );
  }
}

class _Pill extends StatelessWidget {
  const new({
    required this.icon,
    required this.label,
    required this.onPressed,
    required this.color,
    required this.onColor,
  });
  final IconData icon;
  final String label;
  final VoidCallback onPressed;
  final Color color;
  final Color onColor;

  @override
  Widget build(BuildContext context) {
    return M3EButton.icon(
      onPressed: onPressed,
      icon: Icon(icon),
      label: Text(label),
      decoration: buttonColors(color, onColor),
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
