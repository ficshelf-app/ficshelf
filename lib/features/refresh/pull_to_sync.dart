import 'package:ficshelf/core/utils/app_notifications.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/services/connection_service.dart';
import 'package:ficshelf/services/sync_service.dart';
import 'package:ficshelf/services/user_service.dart';
import 'package:flutter/widgets.dart';

const _syncTimeout = Duration(seconds: 15);

Future<void> pullToSync(BuildContext context) async {
  final userId = getIt<UserService>().onlineUserId;
  if (userId == null) return;

  if (!getIt<ConnectionService>().isConnected.value) {
    AppNotifications.showInfo(context, "You're offline. Showing your local library.");
    return;
  }

  final syncService = getIt<SyncService>();
  await syncService.sync(userId).timeout(_syncTimeout, onTimeout: () => 0);
  if (syncService.lastError.value != null && context.mounted) {
    AppNotifications.showError(context, "Couldn't sync. Try again later.");
  }
}
