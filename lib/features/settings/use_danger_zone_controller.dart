import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:ficshelf/core/database/fics_dao.dart';
import 'package:ficshelf/core/network/dto/app_user.dart';
import 'package:ficshelf/core/utils/error_reporter.dart';
import 'package:ficshelf/core/utils/run_confirmed_action.dart';
import 'package:ficshelf/features/settings/use_account_controller.dart' show confirmLogoutAndLeave;
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/router.gr.dart';
import 'package:ficshelf/services/connection_service.dart';
import 'package:ficshelf/services/trash_service.dart';
import 'package:ficshelf/services/user_service.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

typedef DangerZoneControllerState = ({
  AppUser? user,
  bool isConnected,
  Future<void> Function() onDeleteAllData,
  Future<void> Function() onDeleteAccount,
});

DangerZoneControllerState useDangerZoneController() {
  final context = useContext();
  final ficsDao = getIt<FicsDao>();
  final auth = getIt<Auth>();
  final trashService = getIt<TrashService>();
  final errorReporter = getIt<ErrorReporter>();
  final user = useValueListenable(getIt<UserService>().currentUser);
  final isConnected = useValueListenable(getIt<ConnectionService>().isConnected);

  final onDeleteAccount = useCallback(() async {
    if (user?.isOffline == true) {
      await confirmLogoutAndLeave(context, isOffline: true);
      return;
    }

    final didDelete = await runConfirmedAction(
      context,
      icon: M3EIcons.person_remove_rounded,
      title: 'Delete Account?',
      body:
          'This action is irreversible and will delete all your fic data. Are you absolutely sure?',
      confirmLabel: 'Delete Permanently',
      confirmIcon: M3EIcons.delete_forever_rounded,
      isDestructive: true,
      action: () async {
        await Supabase.instance.client.rpc<void>('delete_user');
        await auth.signOut();
      },
      errorMessage: 'Error deleting account',
      errorReporter: errorReporter,
    );

    if (didDelete && context.mounted) {
      unawaited(context.router.replaceAll([const LoginRoute()]));
    }
  }, [context, auth, errorReporter, user]);

  final onDeleteAllData = useCallback(() async {
    await runConfirmedAction(
      context,
      icon: M3EIcons.auto_delete_rounded,
      title: 'Delete All Data?',
      body: 'This will permanently remove all fics from your library. This cannot be undone.',
      confirmLabel: 'Delete All',
      confirmIcon: M3EIcons.delete_sweep_rounded,
      isDestructive: true,
      action: () async {
        if (user?.isOnline == true) {
          await trashService.deleteAllFics();
        } else {
          await ficsDao.deleteAllFics();
        }
      },
      successMessage: 'All data deleted successfully!',
      errorMessage: 'Error deleting all data',
      errorReporter: errorReporter,
    );
  }, [context, errorReporter, ficsDao, trashService, user]);

  return (
    user: user,
    isConnected: isConnected,
    onDeleteAllData: onDeleteAllData,
    onDeleteAccount: onDeleteAccount,
  );
}
