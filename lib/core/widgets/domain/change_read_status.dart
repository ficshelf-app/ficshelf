import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/database/fics_dao.dart';
import 'package:ficshelf/core/model/read_status.dart';
import 'package:ficshelf/core/utils/app_haptics.dart';
import 'package:ficshelf/core/utils/error_reporter.dart';
import 'package:ficshelf/core/widgets/domain/celebration_overlay.dart';
import 'package:ficshelf/injector.dart';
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
      if (context.mounted) {
        await showCelebrationOverlay(context);
      }
    } else {
      AppHaptics.confirm();
    }
  } catch (e, stackTrace) {
    if (context.mounted) {
      errorReporter.handle(
        e,
        stackTrace,
        context: context,
        message: "Couldn't update status. Try again",
      );
    }
  }
}
