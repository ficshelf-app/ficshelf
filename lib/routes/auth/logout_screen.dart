import 'package:ficshelf/components/modern_dialog.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/services/user_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';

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

    return const Scaffold(body: Center(child: CircularProgressIndicator()));
  }

  Future<void> _handleLogout(BuildContext context) async {
    final userService = getIt<UserService>();

    if (userService.currentUser.value?.isOffline == true) {
      final confirmed = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (context) => ModernDialog(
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
          GoRouter.of(context).pop();
        }
        return;
      }
    }

    await userService.logout();

    if (context.mounted) {
      while (GoRouter.of(context).canPop()) {
        GoRouter.of(context).pop();
      }

      GoRouter.of(context).replace("/login");
    }
  }
}
