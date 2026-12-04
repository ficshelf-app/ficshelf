import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/widgets/branding_header.dart';
import 'package:ficshelf/core/widgets/busy_icon.dart';
import 'package:ficshelf/features/auth/use_biometric_gate_controller.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class BiometricGate extends HookWidget {
  const new({required this.child, super.key});
  final Widget child;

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
                body: SafeArea(
                  child: Center(
                    child: SingleChildScrollView(
                      padding: const .all(AppSpacing.xl),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 420),
                        child: Column(
                          mainAxisAlignment: .center,
                          children: [
                            const BrandingHeader(
                              title: 'App locked',
                              subtitle: 'Please authenticate to open FicShelf',
                            ),
                            const SizedBox(height: AppSpacing.xl),
                            if (controller.errorMessage case final message?) ...[
                              Text(
                                message,
                                textAlign: .center,
                                style: M3ETheme.of(context).typeScale.bodyMedium
                                    .copyWith(color: M3ETheme.of(context).colorScheme.error),
                              ).paddingSymmetric(horizontal: AppSpacing.xl),
                              const SizedBox(height: AppSpacing.md),
                            ],
                            M3EButton.icon(
                              onPressed: controller.isAuthenticating
                                  ? null
                                  : controller.onAuthenticate,
                              size: M3EButtonSize.md,
                              icon: BusyIcon(
                                busy: controller.isAuthenticating,
                                icon: const Icon(M3EIcons.fingerprint),
                              ),
                              label: const Text('Authenticate'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
