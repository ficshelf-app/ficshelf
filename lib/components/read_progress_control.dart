import 'package:ficshelf/components/celebration_overlay.dart';
import 'package:ficshelf/components/fields/date_form_field.dart';
import 'package:ficshelf/components/fields/read_chapter_form_field.dart';
import 'package:ficshelf/components/fields/single_select_button.dart';
import 'package:ficshelf/database/database.dart';
import 'package:ficshelf/database/fics_dao.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/models/read_status.dart';
import 'package:ficshelf/utils/error_reporter.dart';
import 'package:ficshelf/services/haptics_service.dart';
import 'package:flutter/material.dart';
import 'package:widgetbook_annotation/widgetbook_annotation.dart' as widgetbook;
import 'package:ficshelf/models/fic_status.dart';

class ReadProgressControl extends StatelessWidget {
  final Fic fic;
  final bool compact;

  const ReadProgressControl({super.key, required this.fic, this.compact = false});

  @override
  Widget build(BuildContext context) {
    final db = getIt<FicsDao>();
    final haptics = getIt<HapticsService>();
    final errorReporter = getIt<ErrorReporter>();

    return Column(
      mainAxisSize: .min,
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
                await haptics.heavy();
                if (context.mounted) {
                  await showCelebrationOverlay(context);
                }
              } else {
                await haptics.medium();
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
        if (fic.readStatus == .reading || fic.readStatus == .abandoned) ...[
          const SizedBox(height: 8.0),
          ReadChapterFormField(
            value: fic.readChapter ?? 1,
            maxValue: fic.chapters ?? 1,
            compact: compact,
            onChanged: (newValue) async {
              try {
                await db.updateReadChapter(fic.id, newValue);
                await haptics.light();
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
        ],
        if (fic.readStatus == .finished) ...[
          const SizedBox(height: 8.0),
          DateFormField(
            label: "Finished on",
            useCompact: compact,
            initialDate: fic.finishedAt,
            onDateSelected: (updated) async {
              try {
                await db.updateFinishedAt(fic.id, updated);
                await haptics.light();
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
      ],
    );
  }
}

@widgetbook.UseCase(name: 'Reading', type: ReadProgressControl)
Widget buildReadProgressControlReadingUseCase(BuildContext context) {
  return ReadProgressControl(
    fic: Fic(
      id: '1',
      title: 'Sample',
      author: 'Author',
      words: 1000,
      chapters: 10,
      readChapter: 5,
      status: FicStatus.complete,
      readStatus: ReadStatus.reading,
      tags: '[]',
      isDeleted: false,
      addedAt: DateTime.now().toUtc(),
      modifiedAt: DateTime.now().toUtc(),
    ),
  );
}

@widgetbook.UseCase(name: 'Finished', type: ReadProgressControl)
Widget buildReadProgressControlFinishedUseCase(BuildContext context) {
  return ReadProgressControl(
    fic: Fic(
      id: '1',
      title: 'Sample',
      author: 'Author',
      words: 1000,
      chapters: 10,
      readChapter: 10,
      status: FicStatus.complete,
      readStatus: ReadStatus.finished,
      finishedAt: DateTime.now(),
      tags: '[]',
      isDeleted: false,
      addedAt: DateTime.now().toUtc(),
      modifiedAt: DateTime.now().toUtc(),
    ),
  );
}

