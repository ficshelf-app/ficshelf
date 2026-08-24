import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/widgets/branding_header.dart';
import 'package:ficshelf/features/auth/use_biometric_gate_controller.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

class BiometricGate extends HookWidget {
  final Widget child;

  const BiometricGate({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final controller = useBiometricGateController();

    return Listener(
      onPointerDown: (_) => controller.onUserActivity(),
      behavior: .translucent,
      child: Stack(
        children: [
          child,
          if (controller.isLocked)
            Positioned.fill(
              child: Scaffold(
                body: Column(
                  mainAxisAlignment: .center,
                  children: [
                    const BrandingHeader(
                      title: 'App Locked',
                      subtitle: 'Please authenticate to open FicShelf',
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton.icon(
                      onPressed: controller.isAuthenticating ? null : controller.onAuthenticate,
                      icon: controller.isAuthenticating
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.fingerprint),
                      label: Text(
                        controller.isAuthenticating ? 'Authenticating...' : 'Authenticate',
                      ),
                    ),
                  ],
                ).toCenter(),
              ),
            ),
        ],
      ),
    );
  }
}
