import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/network/dto/read_status.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/features/edit/use_fic_form_controller.dart';
import 'package:ficshelf/features/edit/widgets/edit_section.dart';
import 'package:intl/intl.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

const _statusOptions = [
  ReadStatus.unread,
  ReadStatus.reading,
  ReadStatus.finished,
  ReadStatus.abandoned,
];

class EditProgressSection extends StatelessWidget {
  final FicFormController form;

  const EditProgressSection({super.key, required this.form});

  @override
  Widget build(BuildContext context) {
    final status = form.readStatus.value;
    final scheme = M3ETheme.of(context).colorScheme;
    final surface = switch (status) {
      .reading => scheme.primaryContainer,
      .finished => Color.alphaBlend(scheme.success.alphaPercent(28), scheme.surfaceContainerHigh),
      _ => scheme.surfaceContainerLow,
    };
    final foreground = status == .reading ? scheme.onPrimaryContainer : scheme.onSurface;

    return EditSection(
      title: "Reading progress",
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(color: surface, borderRadius: .circular(AppRadius.xl)),
        padding: const .all(AppSpacing.lg),
        child: AnimatedSize(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutCubic,
          alignment: .topCenter,
          child: Column(
            crossAxisAlignment: .stretch,
            spacing: AppSpacing.lg,
            children: [
              M3EButtonGroup(
                spacing: AppSpacing.xs,
                size: M3EButtonSize.custom(height: 34, hPadding: 8),
                actions: [
                  for (final option in _statusOptions)
                    M3EButtonGroupAction(
                      label: Text(option.label, maxLines: 1, overflow: .ellipsis),
                    ),
                ],
                selectedIndex: _statusOptions.indexOf(status),
                onSelectedIndexChanged: (index) {
                  if (index != null) form.readStatus.value = _statusOptions[index];
                },
              ),
              if (status == .reading || status == .abandoned)
                ListenableBuilder(
                  listenable: form.chaptersController,
                  builder: (context, _) => _ChapterProgress(
                    chapter: form.readChapter.value,
                    foreground: foreground,
                    total: int.tryParse(form.chaptersController.text),
                    onChanged: (value) => form.readChapter.value = value,
                  ),
                ),
              if (status == .finished) _FinishedDate(form: form, foreground: foreground),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChapterProgress extends StatelessWidget {
  final int chapter;
  final Color foreground;
  final int? total;
  final ValueChanged<int> onChanged;

  const _ChapterProgress({
    required this.chapter,
    required this.foreground,
    required this.total,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = M3ETheme.of(context);
    final typeScale = theme.typeScale;
    final onSurface = foreground;
    final max = total ?? 1 << 31;
    final current = chapter.clamp(1, max);

    return Column(
      crossAxisAlignment: .stretch,
      children: [
        Row(
          crossAxisAlignment: .baseline,
          textBaseline: .alphabetic,
          spacing: AppSpacing.sm,
          children: [
            Text(
              '$current',
              style: typeScale.displaySmall.copyWith(
                fontWeight: .w800,
                height: 1,
                color: onSurface,
              ),
            ),
            if (total != null)
              Text('of $total chapters', style: typeScale.titleMedium.copyWith(color: onSurface)),
          ],
        ),
        if (total != null && total! > 1)
          M3ESlider(
            value: current.toDouble(),
            min: 1,
            max: total!.toDouble(),
            label: '$current',
            semanticLabel: 'Chapter read',
            onChanged: (v) => onChanged(v.round()),
          ),
        Row(
          spacing: AppSpacing.xs,
          children: [
            M3EIconButton(
              icon: const Icon(M3EIcons.remove_rounded),
              tooltip: 'Previous chapter',
              variant: .tonal,
              onPressed: current > 1 ? () => onChanged(current - 1) : null,
            ),
            M3EIconButton(
              icon: const Icon(M3EIcons.add_rounded),
              tooltip: 'Next chapter',
              variant: .tonal,
              onPressed: current < max ? () => onChanged(current + 1) : null,
            ),
          ],
        ).paddingOnly(top: AppSpacing.sm),
      ],
    );
  }
}

class _FinishedDate extends StatelessWidget {
  final FicFormController form;
  final Color foreground;

  const _FinishedDate({required this.form, required this.foreground});

  @override
  Widget build(BuildContext context) {
    final date = form.finishedDate.value ?? DateTime.now().toUtc();

    return Align(
      alignment: .centerLeft,
      child: M3EButton.icon(
        onPressed: () async {
          final picked = await M3EDatePicker.show(
            context,
            initialDate: date.toLocal(),
            firstDate: DateTime(2000),
            lastDate: DateTime.now(),
          );
          if (picked != null) form.finishedDate.value = picked.toUtc();
        },
        icon: const Icon(M3EIcons.calendar_today),
        label: Text('Finished ${DateFormat.yMMMd().format(date.toLocal())}'),
        decoration: M3EButtonDecoration(
          backgroundColor: WidgetStateProperty.all(foreground.alphaPercent(14)),
          foregroundColor: WidgetStateProperty.all(foreground),
        ),
      ),
    );
  }
}
