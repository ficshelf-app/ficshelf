import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:ficshelf/core/database/fics_dao.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/router.dart';
import 'package:ficshelf/services/refresh_notifications.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

Future<String> _pathFor(NotificationResponse response) async {
  final ficId = response.payload ?? '';
  final fic = ficId.isEmpty ? null : await getIt<FicsDao>().queryFic(ficId).getSingleOrNull();
  return fic == null ? '/library' : '/library/${fic.id}';
}

Future<DeepLink> refreshNotificationDeepLink(PlatformDeepLink deepLink) async {
  final response = await getIt<RefreshNotifications>().launchResponse();
  return response == null ? deepLink : DeepLink.path(await _pathFor(response));
}

void useRefreshNotificationTaps() {
  final router = getIt<AppRouter>();
  final notifications = getIt<RefreshNotifications>();

  useEffect(() {
    unawaited(
      notifications.initialize(
        onTap: (response) => unawaited(_pathFor(response).then(router.navigatePath)),
      ),
    );
    return null;
  }, const []);
}
