import 'package:ficshelf/core/widgets/domain/celebration_overlay.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/database/fics_dao.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/core/network/dto/read_status.dart';
import 'package:ficshelf/core/utils/error_reporter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

Future<void> changeReadStatus(BuildContext context, Fic fic, String? newStatus) async {
  if (newStatus == null) return;

  final db = getIt<FicsDao>();
  final errorReporter = getIt<ErrorReporter>();
  final isFinishing = newStatus == ReadStatus.finished.value && fic.readStatus != .finished;

  try {
    await db.updateReadStatus(
      fic.id,
      .fromValue(newStatus),
      finishedAt: newStatus == ReadStatus.finished.value ? DateTime.now().toUtc() : null,
      readChapter: newStatus == ReadStatus.finished.value ? fic.chapters : fic.readChapter,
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
      errorReporter.handle(e, stackTrace, context: context, message: "Error updating status");
    }
  }
}
