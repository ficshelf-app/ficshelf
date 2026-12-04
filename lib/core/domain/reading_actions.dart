import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/database/fics_dao.dart';
import 'package:ficshelf/core/database/milestones_dao.dart';
import 'package:ficshelf/core/model/read_status.dart';
import 'package:ficshelf/core/utils/app_haptics.dart';
import 'package:ficshelf/core/utils/app_notifications.dart';
import 'package:ficshelf/core/utils/error_reporter.dart';
import 'package:ficshelf/core/utils/run_confirmed_action.dart';
import 'package:ficshelf/core/utils/settings.dart';
import 'package:ficshelf/core/widgets/domain/celebration_overlay.dart';
import 'package:ficshelf/injector.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

const _lateNightWhispers = [
  'Just one more chapter, right?',
  'One more chapter before the bookmark',
  'Past midnight—just one more chapter',
  'Sleep can wait one more chapter',
];

Future<void> changeReadStatus(BuildContext context, Fic fic, ReadStatus newStatus) async {
  final db = getIt<FicsDao>();
  final errorReporter = getIt<ErrorReporter>();
  final settings = getIt<Settings>();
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
      await settings.recordAbandonedFic(fic.id);
    } else if (isFinishing) {
      final wasAbandoned =
          fic.readStatus == .abandoned || await settings.consumeAbandonedFic(fic.id);
      if (wasAbandoned) {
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

Future<void> saveRating(BuildContext context, String ficId, int rating) async {
  try {
    await getIt<FicsDao>().updateRating(ficId, rating == 0 ? null : rating);
  } catch (e, stackTrace) {
    getIt<ErrorReporter>().handle(
      e,
      stackTrace,
      context: context.mounted ? context : null,
      message: "Couldn't update rating. Try again",
    );
  }
}

Future<bool> confirmMoveToTrash(
  BuildContext context, {
  required String ficId,
  required String title,
  required String author,
}) => runConfirmedAction(
  context,
  icon: M3EIcons.delete_outline_rounded,
  title: 'Delete fic?',
  body:
      'Are you sure you want to delete "$title" by $author?\n\nYou can restore it later from Trash.',
  confirmLabel: 'Move to trash',
  confirmIcon: M3EIcons.delete_sweep_outlined,
  isDestructive: true,
  action: () => getIt<FicsDao>().deleteFic(ficId),
  successMessage: 'Moved to trash',
  errorMessage: "Couldn't delete fic. Try again",
);

Future<void> saveReadChapter(BuildContext context, Fic fic, int chapter, {DateTime? now}) async {
  try {
    await getIt<FicsDao>().updateReadChapter(fic.id, chapter);
    AppHaptics.step();
    final previousChapter = fic.readChapter ?? 0;
    if (chapter >= 10 && chapter > previousChapter) {
      final localNow = (now ?? DateTime.now()).toLocal();
      final minutes = localNow.hour * 60 + localNow.minute;
      if (minutes <= 4 * 60 + 30) {
        if (await getIt<Settings>().claimLateNightWhisper(localNow) && context.mounted) {
          final whisper = _lateNightWhispers[localNow.day % _lateNightWhispers.length];
          AppNotifications.showInfo(context, whisper);
        }
      }
    }
  } catch (e, st) {
    getIt<ErrorReporter>().handle(
      e,
      st,
      context: context.mounted ? context : null,
      message: "Couldn't update chapter. Try again",
    );
  }
}
