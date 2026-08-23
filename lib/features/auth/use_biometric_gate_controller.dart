import 'dart:async';

import 'package:ficshelf/core/utils/error_reporter.dart';
import 'package:ficshelf/core/utils/settings.dart';
import 'package:ficshelf/injector.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

typedef BiometricGateControllerState = ({
  bool isLocked,
  bool isAuthenticating,
  VoidCallback onAuthenticate,
  VoidCallback onUserActivity,
});

BiometricGateControllerState useBiometricGateController() {
  final context = useContext();
  final settings = getIt<Settings>();
  final biometricsEnabled = useValueListenable(settings.biometricsEnabled);
  final errorReporter = getIt<ErrorReporter>();

  final isAuthenticating = useState(false);
  final lastActiveTime = useRef(DateTime.now());

  const inactivityTimeout = Duration(minutes: 5);

  void resetInactivityTimer() {
    lastActiveTime.value = DateTime.now();
  }

  void checkInactivity() {
    if (!biometricsEnabled || !settings.isUnlocked.value) return;

    final now = DateTime.now();
    if (now.difference(lastActiveTime.value) >= inactivityTimeout) {
      settings.isUnlocked.value = false;
    }
  }

  Future<void> authenticate() async {
    if (isAuthenticating.value) return;
    isAuthenticating.value = true;
    try {
      final didAuthenticate = await settings.localAuth.authenticate(
        localizedReason: 'Please authenticate to open FicShelf',
        biometricOnly: true,
      );
      if (didAuthenticate) {
        settings.isUnlocked.value = true;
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
    if (biometricsEnabled && !settings.isUnlocked.value) {
      authenticate();
    }
    return null;
  }, [biometricsEnabled, settings.isUnlocked.value]);

  useOnAppLifecycleStateChange((previous, current) {
    if (current == .resumed) {
      checkInactivity();
      if (biometricsEnabled && !settings.isUnlocked.value) {
        authenticate();
      }
    } else if (current == .inactive || current == .paused) {
      resetInactivityTimer();
    }
  });

  useEffect(() {
    if (!biometricsEnabled) return null;

    final timer = Timer.periodic(const Duration(seconds: 30), (_) {
      checkInactivity();
    });

    return timer.cancel;
  }, [biometricsEnabled]);

  void onAuthenticate() {
    authenticate();
  }

  return (
    isLocked: biometricsEnabled && !settings.isUnlocked.value,
    isAuthenticating: isAuthenticating.value,
    onAuthenticate: onAuthenticate,
    onUserActivity: resetInactivityTimer,
  );
}
