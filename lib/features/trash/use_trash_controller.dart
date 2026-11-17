import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/database/fics_dao.dart';
import 'package:ficshelf/core/utils/app_haptics.dart';
import 'package:ficshelf/core/utils/app_notifications.dart';
import 'package:ficshelf/core/utils/error_reporter.dart';
import 'package:ficshelf/core/utils/run_confirmed_action.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/router.gr.dart';
import 'package:ficshelf/services/trash_service.dart';
import 'package:ficshelf/services/user_service.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

typedef TrashControllerState = ({
  AsyncSnapshot<List<Fic>> deletedSnapshot,
  List<Fic> fics,
  VoidCallback onRetry,
  void Function(Fic fic) onOpenFic,
  Future<void> Function(Fic fic) onRestore,
  Future<void> Function(Fic fic) onPermanentDelete,
  Future<void> Function() onRestoreAll,
  Future<void> Function() onClearAll,
});

TrashControllerState useTrashController() {
  final context = useContext();
  final db = getIt<FicsDao>();
  final errorReporter = getIt<ErrorReporter>();
  final trashService = getIt<TrashService>();
  final userService = getIt<UserService>();
  final user = useValueListenable(userService.currentUser);

  final attempt = useState(0);
  final deletedSnapshot = useStream(useMemoized(() => db.queryDeleted().watch(), [attempt.value]));
  final onRetry = useCallback(() => attempt.value++, [attempt]);
  final fics = deletedSnapshot.data ?? const <Fic>[];

  final onOpenFic = useCallback(
    (Fic fic) => unawaited(context.router.push(DetailsRoute(ficId: fic.id, initialFic: fic))),
    [context],
  );

  final onRestore = useCallback((Fic fic) async {
    try {
      await db.restoreFic(fic.id);
      AppHaptics.confirm();
      if (!context.mounted) return;
      AppNotifications.showSuccess(context, 'Restored "${fic.title}"');
    } catch (e, st) {
      errorReporter.handle(e, st, context: context, message: 'Error restoring "${fic.title}"');
    }
  }, [context, db, errorReporter]);

  final onPermanentDelete = useCallback((Fic fic) async {
    await runConfirmedAction(
      context,
      icon: M3EIcons.delete_forever_rounded,
      title: 'Permanently Delete?',
      body:
          'Are you sure you want to permanently delete "${fic.title}" by ${fic.author}?\n\nThis action cannot be undone.',
      confirmLabel: 'Delete Permanently',
      confirmIcon: M3EIcons.delete_forever_outlined,
      isDestructive: true,
      action: () async {
        if (user?.isOnline == true) {
          await trashService.permanentlyDeleteFic(fic.id);
        } else {
          await db.permanentlyDeleteFic(fic.id);
        }
      },
      successMessage: 'Permanently deleted "${fic.title}"',
      errorMessage: 'Error permanently deleting "${fic.title}"',
    );
  }, [context, db, trashService, user]);

  final onRestoreAll = useCallback(() async {
    await runConfirmedAction(
      context,
      icon: M3EIcons.settings_backup_restore_rounded,
      title: 'Restore All Fics?',
      body: 'Are you sure you want to restore all fics from the trash?',
      confirmLabel: 'Restore All',
      confirmIcon: M3EIcons.restore_rounded,
      action: () async {
        await db.restoreAllDeleted();
        AppHaptics.confirm();
      },
      successMessage: 'All deleted fics restored',
      errorMessage: 'Error restoring deleted fics',
    );
  }, [context, db]);

  final onClearAll = useCallback(() async {
    await runConfirmedAction(
      context,
      icon: M3EIcons.delete_sweep_rounded,
      title: 'Clear All Deleted?',
      body: 'This will permanently delete ${fics.length} fics. This action cannot be undone.',
      confirmLabel: 'Clear Everything',
      confirmIcon: M3EIcons.auto_delete_outlined,
      isDestructive: true,
      action: () async {
        if (user?.isOnline == true) {
          await trashService.permanentlyDeleteAllDeleted();
        } else {
          await db.permanentlyDeleteAllDeleted();
        }
      },
      successMessage: 'All deleted fics cleared',
      errorMessage: 'Error clearing deleted fics',
    );
  }, [context, db, trashService, user, fics.length]);

  return (
    deletedSnapshot: deletedSnapshot,
    fics: fics,
    onRetry: onRetry,
    onOpenFic: onOpenFic,
    onRestore: onRestore,
    onPermanentDelete: onPermanentDelete,
    onRestoreAll: onRestoreAll,
    onClearAll: onClearAll,
  );
}
