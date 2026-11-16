import 'dart:async';

import 'package:ficshelf/core/utils/app_notifications.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/router.dart';
import 'package:ficshelf/router.gr.dart';
import 'package:ficshelf/services/fic_refresh_service.dart';
import 'package:ficshelf/services/refresh_catch_up.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

void useRefreshCatchUp() {
  final catchUp = getIt<RefreshCatchUp>();
  final router = getIt<AppRouter>();

  Future<void> catchUpAndAnnounce() async {
    final updates = await catchUp.run();
    if (updates.isEmpty) return;
    AppNotifications.showGlobal(
      _describe(updates),
      action: AppNotificationAction(
        label: 'View',
        onPressed: () => unawaited(switch (updates) {
          [final update] => router.push(DetailsRoute(ficId: update.ficId)),
          _ => router.navigate(LibraryRoute()),
        }),
      ),
    );
  }

  useEffect(() {
    unawaited(catchUpAndAnnounce());
    return null;
  }, const []);

  useOnAppLifecycleStateChange((_, current) {
    if (current == .resumed) unawaited(catchUpAndAnnounce());
  });
}

String _describe(List<FicUpdate> updates) => switch (updates) {
  [final update] => switch (update.kind) {
    .completed => '${update.title} is complete',
    .newChapters => '${update.title} has new chapters',
  },
  _ => '${updates.length} fics updated',
};
