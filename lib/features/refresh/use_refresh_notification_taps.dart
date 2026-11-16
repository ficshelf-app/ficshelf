import 'dart:async';

import 'package:ficshelf/injector.dart';
import 'package:ficshelf/router.dart';
import 'package:ficshelf/router.gr.dart';
import 'package:ficshelf/services/refresh_notifications.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

void useRefreshNotificationTaps() {
  final router = getIt<AppRouter>();
  final notifications = getIt<RefreshNotifications>();

  useEffect(() {
    void open(NotificationResponse? response) {
      if (response == null) return;
      unawaited(switch (response.payload) {
        final ficId? => router.push(DetailsRoute(ficId: ficId)),
        null => router.navigate(LibraryRoute()),
      });
    }

    unawaited(() async {
      await notifications.initialize(onTap: open);
      open(await notifications.launchResponse());
    }());
    return null;
  }, const []);
}
