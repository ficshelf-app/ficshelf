import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/widgets/domain/celebration_overlay.dart';
import 'package:ficshelf/core/widgets/fields/date_form_field.dart';
import 'package:ficshelf/core/widgets/domain/read_chapter_form_field.dart';
import 'package:ficshelf/core/widgets/fields/single_select_button.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/database/fics_dao.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/core/network/dto/read_status.dart';
import 'package:ficshelf/core/utils/error_reporter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

class ReadProgressControl extends StatelessWidget {
  final Fic fic;
  final bool compact;

  const ReadProgressControl({super.key, required this.fic, this.compact = false});

  @override
  Widget build(BuildContext context) {
    final db = getIt<FicsDao>();
    final errorReporter = getIt<ErrorReporter>();

    return Column(
      mainAxisSize: .max,
      mainAxisAlignment: .spaceEvenly,
      crossAxisAlignment: .stretch,
      children: [
        SingleSelectButton(
          label: "Reading Status",
          showLabel: false,
          selected: fic.readStatus.value,
          options: {
            ReadStatus.unread.value: ReadStatus.unread.label,
            ReadStatus.reading.value: ReadStatus.reading.label,
            ReadStatus.finished.value: ReadStatus.finished.label,
          },
          hiddenOptions: {ReadStatus.abandoned.value: ReadStatus.abandoned.label},
          compact: compact,
          onChanged: (newStatus) async {
            if (newStatus == null) return;

            final isFinishing =
                newStatus == ReadStatus.finished.value && fic.readStatus != .finished;

            try {
              await db.updateReadStatus(
                fic.id,
                .fromValue(newStatus),
                finishedAt: newStatus == ReadStatus.finished.value ? DateTime.now().toUtc() : null,
                readChapter: newStatus == ReadStatus.finished.value
                    ? fic.chapters
                    : fic.readChapter,
              );

              if (isFinishing) {
                await HapticFeedback.heavyImpact();
                if (context.mounted) {
                  await showCelebrationOverlay(context);
                }
              } else {
                await HapticFeedback.mediumImpact();
              }
            } catch (e, stackTrace) {
              if (context.mounted) {
                errorReporter.handle(
                  e,
                  stackTrace,
                  context: context,
                  message: "Error updating status",
                );
              }
            }
          },
        ),
        if (!compact && fic.readStatus != .unread) const SizedBox(height: 16),
        if (fic.readStatus == .reading || fic.readStatus == .abandoned)
          ReadChapterFormField(
            value: fic.readChapter ?? 1,
            maxValue: fic.chapters ?? 1,
            compact: compact,
            onChanged: (newValue) async {
              try {
                await db.updateReadChapter(fic.id, newValue);
                await HapticFeedback.lightImpact();
              } catch (e, stackTrace) {
                if (context.mounted) {
                  errorReporter.handle(
                    e,
                    stackTrace,
                    context: context,
                    message: "Error updating read chapter",
                  );
                }
              }
            },
          ),
        if (fic.readStatus == .finished)
          DateFormField(
            label: "Finished on",
            useCompact: compact,
            initialDate: fic.finishedAt,
            onDateSelected: (updated) async {
              try {
                await db.updateFinishedAt(fic.id, updated);
                await HapticFeedback.lightImpact();
              } catch (e, stackTrace) {
                if (context.mounted) {
                  errorReporter.handle(
                    e,
                    stackTrace,
                    context: context,
                    message: "Error updating finished date",
                  );
                }
              }
            },
          ),
      ],
    ).expanded();
  }
}
