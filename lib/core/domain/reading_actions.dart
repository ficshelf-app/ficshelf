import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/database/fics_dao.dart';
import 'package:ficshelf/core/database/milestones_dao.dart';
import 'package:ficshelf/core/model/read_status.dart';
import 'package:ficshelf/core/utils/app_haptics.dart';
import 'package:ficshelf/core/utils/error_reporter.dart';
import 'package:ficshelf/core/utils/settings.dart';
import 'package:ficshelf/core/widgets/domain/celebration_overlay.dart';
import 'package:ficshelf/injector.dart';
import 'package:material_ui/material_ui.dart';

Future<void> changeReadStatus(BuildContext context, Fic fic, ReadStatus newStatus) async {
  final db = getIt<FicsDao>();
  final errorReporter = getIt<ErrorReporter>();
  final settings = getIt.isRegistered<Settings>() ? getIt<Settings>() : null;
  final isFinished = newStatus == .finished;
  final isFinishing = isFinished && fic.readStatus != .finished;

  try {
    await db.updateReadStatus(
      fic.id,
      newStatus,
      finishedAt: isFinished ? DateTime.now().toUtc() : null,
      readChapter: isFinished ? fic.chapters : fic.readChapter,
    );

    if (newStatus == .abandoned || (fic.readStatus == .abandoned && newStatus == .reading)) {
      await settings?.recordAbandonedFic(fic.id);
    } else if (isFinishing) {
      final wasAbandoned =
          fic.readStatus == .abandoned || (await settings?.consumeAbandonedFic(fic.id) ?? false);
      if (wasAbandoned && getIt.isRegistered<MilestonesDao>()) {
        await getIt<MilestonesDao>().insertUnlocks(['redemption_arc'], DateTime.now().toUtc());
      }
    }

    if (isFinishing) {
      if (context.mounted) {
        await showCelebrationOverlay(context);
      }
    } else {
      AppHaptics.confirm();
    }
  } catch (e, stackTrace) {
    errorReporter.handle(
      e,
      stackTrace,
      context: context.mounted ? context : null,
      message: "Couldn't update status. Try again",
    );
  }
}

Future<void> saveReadChapter(BuildContext context, Fic fic, int chapter) async {
  try {
    await getIt<FicsDao>().updateReadChapter(fic.id, chapter);
    AppHaptics.step();
  } catch (e, st) {
    getIt<ErrorReporter>().handle(
      e,
      st,
      context: context.mounted ? context : null,
      message: "Couldn't update chapter. Try again",
    );
  }
}
