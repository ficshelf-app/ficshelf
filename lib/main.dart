import 'dart:async';
import 'dart:io' show Platform;

import 'package:better_share_handler/better_share_handler.dart';
import 'package:ficshelf/bootstrap.dart';
import 'package:ficshelf/core/environments.dart';
import 'package:ficshelf/core/theme/themes.dart';
import 'package:ficshelf/core/utils/app_notifications.dart';
import 'package:ficshelf/core/widgets/desktop_screen_banner.dart';
import 'package:ficshelf/features/auth/biometric_gate.dart';
import 'package:ficshelf/features/refresh/use_refresh_catch_up.dart';
import 'package:ficshelf/features/refresh/use_refresh_notification_taps.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/router.dart';
import 'package:ficshelf/router.gr.dart';
import 'package:ficshelf/services/background_refresh.dart';
import 'package:ficshelf/services/update_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:marionette_flutter/marionette_flutter.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

void main() async {
  if (kDebugMode) {
    final logCollector = PrintLogCollector();
    final originalDebugPrint = debugPrint;
    debugPrint = (message, {wrapWidth}) {
      if (message != null) {
        logCollector.addLog(message);
      }
      originalDebugPrint(message, wrapWidth: wrapWidth);
    };
    MarionetteBinding.ensureInitialized(MarionetteConfiguration(logCollector: logCollector));
  } else {
    WidgetsFlutterBinding.ensureInitialized();
  }
  await bootstrapCore(environment: appEnvironment);
  unawaited(getIt<SweepScheduler>().initialize());
  runApp(kDebugMode ? const MarionetteDeviceConfig(child: FicShelfApp()) : const FicShelfApp());
}

class FicShelfApp extends HookWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final router = getIt<AppRouter>();
    final routerConfig = useMemoized(
      () => router.config(includePrefixMatches: true, deepLinkBuilder: refreshNotificationDeepLink),
    );
    useRefreshCatchUp();
    useRefreshNotificationTaps();
    useEffect(() {
      unawaited(getIt<UpdateService>().checkIfDue());
      return null;
    }, const []);

    useEffect(() {
      if (kIsWeb || (!Platform.isAndroid && !Platform.isIOS)) return null;

      Future<void> openShared(SharedMedia? media) async {
        final url = media?.content;
        if (url == null) return;

        await router.untilReady();
        if (!context.mounted) return;

        unawaited(router.push(EditRoute(url: url)));
      }

      final sub = ShareHandlerPlatform.instance.sharedMediaStream.listen(openShared);
      unawaited(ShareHandlerPlatform.instance.getInitialSharedMedia().then(openShared));

      return sub.cancel;
    }, const []);

    return M3ETheme(
      data: Themes.m3e,
      autoTheming: true,
      dynamicColoring: true,
      child: Builder(
        builder: (context) => MaterialApp.router(
          title: 'FicShelf',
          color: Theme.of(context).colorScheme.surface,
          theme: Theme.of(context),
          routerConfig: routerConfig,
          builder: (context, child) {
            return BiometricGate(
              child: AppNotificationsHost(child: DesktopScreenBanner(child: child!)),
            );
          },
        ),
      ),
    );
  }
}
