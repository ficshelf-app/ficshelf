import 'package:fic_tracker/hooks/biometric_setting_hook.dart';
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

    Future<void> authenticate() async {
      try {
        final didAuthenticate = await localAuth.authenticate(
          localizedReason: 'Please authenticate to open Fic Tracker',
          biometricOnly: true,
        );
        if (didAuthenticate) {
          isAuthenticated.value = true;
        }
      } on PlatformException {
        // Handle error
      }
    }

    useEffect(() {
      if (biometricSetting.isEnabled && !isAuthenticated.value) {
        authenticate();
      }
      return null;
    }, [biometricSetting.isEnabled]);

    if (!biometricSetting.isEnabled) {
      return child;
    }

    if (isAuthenticated.value) {
      return child;
    }

    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.fingerprint, size: 80),
            const SizedBox(height: 24),
            Text('Fic Tracker is Locked', style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 8),
            const Text('Please authenticate to continue.'),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: authenticate,
              icon: const Icon(Icons.fingerprint),
              label: const Text('Authenticate'),
            ),
          ],
        ),
      ),
    );
  }
}
