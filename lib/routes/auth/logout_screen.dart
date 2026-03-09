import 'package:auto_route/auto_route.dart';
import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/components/custom/custom_dialog.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/services/user_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:ficshelf/router.gr.dart';

@RoutePage()
class LogoutScreen extends HookWidget {
  const LogoutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    useEffect(() {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _handleLogout(context);
      });
      return null;
    }, const []);

    return Scaffold(body: const CircularProgressIndicator().toCenter());
  }

  Future<void> _handleLogout(BuildContext context) async {
    final userService = getIt<UserService>();

    if (userService.currentUser.value?.isOffline == true) {
      final confirmed = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (context) => CustomDialog(
          icon: Icons.warning_rounded,
          title: 'Data Loss Warning',
          body:
              'You are using the app in offline mode. Logging out will permanently delete all your data as there is no cloud backup.',
          primaryActionLabel: 'Delete Everything',
          primaryActionIcon: Icons.delete_forever_outlined,
          onPrimaryAction: () => Navigator.of(context).pop(true),
          onSecondaryAction: () => Navigator.of(context).pop(false),
          isDestructive: true,
        ),
      );

      if (confirmed != true) {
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
}
