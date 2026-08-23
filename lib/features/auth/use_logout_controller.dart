import 'package:auto_route/auto_route.dart';
import 'package:ficshelf/core/utils/run_confirmed_action.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/routes/router.gr.dart';
import 'package:ficshelf/services/user_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

typedef LogoutControllerState = ({VoidCallback onLogoutRequested});

LogoutControllerState useLogoutController() {
  final context = useContext();
  final userService = getIt<UserService>();
  final isHandled = useRef(false);

  void handleLogout() async {
    if (isHandled.value) return;
    isHandled.value = true;

    if (userService.currentUser.value?.isOffline == true) {
      final confirmed = await runConfirmedAction(
        context,
        icon: Icons.warning_rounded,
        title: 'Data Loss Warning',
        body:
            'You are using the app in offline mode. Logging out will permanently delete all your data as there is no cloud backup.',
        confirmLabel: 'Delete Everything',
        confirmIcon: Icons.delete_forever_outlined,
        isDestructive: true,
        barrierDismissible: false,
        action: () async {},
      );

      if (!confirmed) {
        if (context.mounted) {
          context.router.maybePop();
        }
        return;
      }
    }

    await userService.logout();

    if (context.mounted) {
      context.router.replaceAll([const LoginRoute()]);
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

  return (onLogoutRequested: handleLogout);
}
