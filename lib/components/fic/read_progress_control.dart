import 'package:ficshelf/components/forms/date_form_field.dart';
import 'package:ficshelf/components/forms/read_chapter_input.dart';
import 'package:ficshelf/components/forms/single_select_button.dart';
import 'package:ficshelf/database/database.dart';
import 'package:ficshelf/hooks/error_hooks.dart';
import 'package:ficshelf/hooks/repository_hooks.dart';
import 'package:ficshelf/models/enums.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

class ReadProgressControl extends HookWidget {
  final Fic fic;
  final VoidCallback? onUpdate;
  final bool compact;

  const ReadProgressControl({super.key, required this.fic, this.onUpdate, this.compact = false});

  @override
  Widget build(BuildContext context) {
    final db = useDb();
    final errorReporter = useErrorReporter();

    return Column(
      mainAxisSize: .min,
      crossAxisAlignment: .stretch,
      children: [
        SingleSelectButton(
          label: null,
          selected: fic.readStatus.value,
          options: {
            ReadStatus.unread.value: ReadStatus.unread.label,
            ReadStatus.reading.value: ReadStatus.reading.label,
            ReadStatus.finished.value: ReadStatus.finished.label,
          },
          hiddenOptions: {ReadStatus.abandoned.value: ReadStatus.abandoned.label},
          compact: compact,
          onChanged: (newStatus) async {
            try {
              await db.updateReadStatus(
                fic.id,
                .fromValue(newStatus),
                finishedAt: newStatus == 'finished' ? DateTime.now() : null,
                readChapter: newStatus == 'finished' ? fic.chapters : fic.readChapter,
              );

              onUpdate?.call();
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
          ReadChapterInput(
            value: fic.readChapter ?? 1,
            maxValue: fic.chapters ?? 1,
            onChanged: (newValue) async {
              try {
                await db.updateReadChapter(fic.id, newValue);
                onUpdate?.call();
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
            useCompact: true,
            initialDate: fic.finishedAt,
            onDateSelected: (updated) async {
              try {
                await db.updateFinishedAt(fic.id, updated);

                onUpdate?.call();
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
