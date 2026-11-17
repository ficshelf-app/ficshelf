import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:ficshelf/core/utils/error_reporter.dart';
import 'package:ficshelf/features/auth/logout_screen.dart' show LogoutScreen;
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/router.gr.dart';
import 'package:ficshelf/services/user_service.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_ui/material_ui.dart';

/// Performs the logout once [LogoutScreen] is displayed.
///
/// This route only runs the teardown. It is reached exclusively via
/// `router.replaceAll`, which discards the navigation stack beneath it, so it
/// must never ask the user anything here — a cancel performed on this screen
/// would have nothing to return to. The offline data-loss confirmation
/// therefore lives in the calling screen (see
/// `confirmLogoutAndLeave` in `use_account_controller.dart`), before the
/// navigation happens.
void useLogoutController() {
  final context = useContext();
  final userService = getIt<UserService>();
  final isHandled = useRef(false);

  Future<void> handleLogout() async {
    if (isHandled.value) return;
    isHandled.value = true;

    try {
      await userService.logout();
    } catch (e, stackTrace) {
      getIt<ErrorReporter>().log(e, stackTrace);
    }

    if (context.mounted) {
      unawaited(context.router.replaceAll([const LoginRoute()]));
    }
  }

  useEffect(() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (context.mounted) {
        handleLogout();
      }
    });
    return null;
  }, [context]);
}
