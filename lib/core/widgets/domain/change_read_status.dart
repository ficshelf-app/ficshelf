import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/database/fics_dao.dart';
import 'package:ficshelf/core/network/dto/read_status.dart';
import 'package:ficshelf/core/utils/error_reporter.dart';
import 'package:ficshelf/core/widgets/domain/celebration_overlay.dart';
import 'package:ficshelf/injector.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

Future<void> changeReadStatus(BuildContext context, Fic fic, ReadStatus newStatus) async {
  final db = getIt<FicsDao>();
  final errorReporter = getIt<ErrorReporter>();
  final isFinished = newStatus == .finished;
  final isFinishing = isFinished && fic.readStatus != .finished;

  try {
    await db.updateReadStatus(
      fic.id,
      newStatus,
      finishedAt: isFinished ? DateTime.now().toUtc() : null,
      readChapter: isFinished ? fic.chapters : fic.readChapter,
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
      errorReporter.handle(e, stackTrace, context: context, message: 'Error updating status');
    }
  }
}
