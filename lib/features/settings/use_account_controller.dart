import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/database/fics_dao.dart';
import 'package:ficshelf/core/network/dto/app_user.dart';
import 'package:ficshelf/core/utils/app_notifications.dart';
import 'package:ficshelf/core/utils/run_confirmed_action.dart';
import 'package:ficshelf/features/auth/logout_screen.dart' show LogoutScreen;
import 'package:ficshelf/features/settings/widgets/change_password_sheet.dart';
import 'package:ficshelf/features/wrapped/wrapped_deck.dart';
import 'package:ficshelf/features/wrapped/wrapped_stats_query.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/router.gr.dart';
import 'package:ficshelf/services/connection_service.dart';
import 'package:ficshelf/services/sync_service.dart';
import 'package:ficshelf/services/user_service.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

typedef AccountControllerState = ({
  AppUser? user,
  bool isConnected,
  bool isSyncing,
  String? syncError,
  DateTime? lastSyncAt,
  AsyncSnapshot<int?> ficCount,
  VoidCallback onOpenWrapped,
  Future<void> Function() onSyncNow,
  VoidCallback onChangePassword,
  VoidCallback onLogout,
});

AccountControllerState useAccountController() {
  final context = useContext();
  final ficsDao = getIt<FicsDao>();
  final syncService = getIt<SyncService>();
  final userService = getIt<UserService>();
  final user = useValueListenable(userService.currentUser);
  final isConnected = useValueListenable(getIt<ConnectionService>().isConnected);
  final isSyncing = useValueListenable(syncService.isSyncing);
  final lastSyncAt = useValueListenable(syncService.lastSyncAt);
  final syncError = useValueListenable(syncService.lastError);
  final ficCount = useStream(useMemoized(() => ficsDao.queryFicCount().watchSingleOrNull()));
  final tapCount = useState(0);

  final onOpenWrapped = useCallback(() async {
    tapCount.value++;
    if (tapCount.value < 5) return;
    tapCount.value = 0;
    final years = await getIt<Database>().wrappedYears();
    if (!context.mounted) return;
    switch (years) {
      case [final latest, ...]:
        await context.router.push(WrappedStoryRoute(year: latest));
      case []:
        AppNotifications.show(
          context,
          'Finish $kWrappedMinimumFics fics in a year to unlock your Wrapped',
        );
    }
  }, [context, tapCount]);

  final onSyncNow = useCallback(() async {
    if (isSyncing || user?.isOnline != true) return;

    final result = await syncService.sync(user!.id);
    if (!context.mounted) return;

    if (syncService.lastError.value != null) {
      AppNotifications.showError(context, "Couldn't sync. Try again");
    } else if (result > 0) {
      AppNotifications.show(context, 'Successfully synced $result items');
    } else {
      AppNotifications.show(context, 'Nothing to sync');
    }
  }, [context, isSyncing, syncService, user]);

  final onChangePassword = useCallback(() {
    unawaited(ChangePasswordSheet.show(context, onSave: userService.updatePassword));
  }, [context, userService]);

  final onLogout = useCallback(() async {
    await confirmLogoutAndLeave(context, isOffline: user?.isOffline == true);
  }, [context, user]);

  return (
    user: user,
    isConnected: isConnected,
    isSyncing: isSyncing,
    syncError: syncError,
    lastSyncAt: lastSyncAt,
    ficCount: ficCount,
    onOpenWrapped: onOpenWrapped,
    onSyncNow: onSyncNow,
    onChangePassword: onChangePassword,
    onLogout: onLogout,
  );
}

/// Confirms the offline data-loss warning, then hands off to [LogoutRoute].
///
/// The confirmation runs *before* navigating on purpose. [LogoutRoute] is
/// entered with `router.replaceAll`, which discards every route beneath it, so
/// a cancel performed after arriving has nothing left to pop back to and would
/// strand the user on [LogoutScreen]'s bare spinner. Cancelling here simply
/// does nothing, which leaves the caller exactly where it was.
Future<void> confirmLogoutAndLeave(BuildContext context, {required bool isOffline}) async {
  if (isOffline) {
    final confirmed = await runConfirmedAction(
      context,
      icon: M3EIcons.warning_rounded,
      title: 'Delete local data?',
      body: 'You are using the app in offline mode. Logging out will permanently delete all your data as there is no cloud backup.',
      confirmLabel: 'Delete everything',
      confirmIcon: M3EIcons.delete_forever_outlined,
      isDestructive: true,
      barrierDismissible: false,
      action: () async {},
    );

    if (!confirmed) return;
  }

  if (context.mounted) {
    unawaited(context.router.replaceAll([const LogoutRoute()]));
  }
}
