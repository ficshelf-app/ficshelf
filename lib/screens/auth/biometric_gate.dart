import 'package:ficshelf/components/auth/branding_header.dart';
import 'package:ficshelf/hooks/biometric_setting_hook.dart';
import 'package:ficshelf/hooks/error_hooks.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:local_auth/local_auth.dart';

class BiometricGate extends HookWidget {
  final Widget child;

  const BiometricGate({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final biometricSetting = useBiometricSetting();
    final isAuthenticated = useState(false);
    final localAuth = useMemoized(() => LocalAuthentication());
    final errorReporter = useErrorReporter();
    final isAuthenticating = useState(false);

    Future<void> authenticate() async {
      if (isAuthenticating.value) return;
      isAuthenticating.value = true;
      try {
        final didAuthenticate = await localAuth.authenticate(
          localizedReason: 'Please authenticate to open FicShelf',
          biometricOnly: true,
        );
        if (didAuthenticate) {
          isAuthenticated.value = true;
        }
      } on PlatformException catch (e, stack) {
        if (context.mounted) {
          errorReporter.handle(e, stack, context: context, message: 'Authentication failed');
        }
      } finally {
        isAuthenticating.value = false;
      }
    }

    useEffect(() {
      if (biometricSetting.isEnabled && !isAuthenticated.value) {
        authenticate();
      }
      return null;
    }, [biometricSetting.isEnabled]);

    return Stack(
      children: [
        child,
        if (biometricSetting.isEnabled && !isAuthenticated.value)
          Positioned.fill(
            child: Scaffold(
              body: Center(
                child: Column(
                  mainAxisAlignment: .center,
                  children: [
                    const BrandingHeader(
                      title: 'App Locked',
                      subtitle: 'Please authenticate to open FicShelf',
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton.icon(
                      onPressed: isAuthenticating.value ? null : authenticate,
                      icon: isAuthenticating.value
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.fingerprint),
                      label: Text(isAuthenticating.value ? 'Authenticating...' : 'Authenticate'),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}
