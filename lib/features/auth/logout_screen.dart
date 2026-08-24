import 'package:auto_route/auto_route.dart';
import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/features/auth/use_logout_controller.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

@RoutePage()
class LogoutScreen extends HookWidget {
  const LogoutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    useLogoutController();

    return Scaffold(body: const CircularProgressIndicator().toCenter());
  }
}
