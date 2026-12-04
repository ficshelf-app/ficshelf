import 'dart:async';

import 'package:ficshelf/core/utils/app_notifications.dart';
import 'package:ficshelf/core/utils/settings.dart';
import 'package:ficshelf/core/utils/user_message.dart';
import 'package:ficshelf/injector.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:local_auth/local_auth.dart';

const _lockTurnedOffMessage = 'Biometric lock turned off: no screen lock on this device';

typedef BiometricGateControllerState = ({
  bool isLocked,
  bool isAuthenticating,
  String? errorMessage,
  VoidCallback onAuthenticate,
  VoidCallback onUserActivity,
});

BiometricGateControllerState useBiometricGateController() {
  final settings = getIt<Settings>();
  final biometricsEnabled = useValueListenable(settings.biometricsEnabled);
  final isUnlocked = useValueListenable(settings.isUnlocked);

  final isAuthenticating = useState(false);
  final errorMessage = useState<String?>(null);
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

  void turnLockOff() {
    settings.biometricsEnabled.value = false;
    AppNotifications.showGlobal(_lockTurnedOffMessage);
  }

  Future<void> authenticate() async {
    if (isAuthenticating.value) return;
    isAuthenticating.value = true;
    errorMessage.value = null;
    try {
      final didAuthenticate = await settings.localAuth.authenticate(
        localizedReason: 'Please authenticate to open FicShelf',
      );
      if (didAuthenticate) {
        settings.isUnlocked.value = true;
      }
    } on LocalAuthException catch (e) {
      switch (e.code) {
        case .userCanceled || .systemCanceled || .authInProgress:
          break;
        case .noCredentialsSet || .noBiometricsEnrolled || .noBiometricHardware:
          turnLockOff();
        case _:
          errorMessage.value = userMessage(e);
      }
    } finally {
      isAuthenticating.value = false;
    }
  }

  useEffect(() {
    if (settings.biometricsDisabledAtStartup) {
      SchedulerBinding.instance.addPostFrameCallback((_) {
        AppNotifications.showGlobal(_lockTurnedOffMessage);
      });
    }
    return null;
  }, const []);

  useEffect(() {
    if (biometricsEnabled && !isUnlocked) {
      authenticate();
    }
    return null;
  }, [biometricsEnabled, isUnlocked]);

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
    isLocked: biometricsEnabled && !isUnlocked,
    isAuthenticating: isAuthenticating.value,
    errorMessage: errorMessage.value,
    onAuthenticate: onAuthenticate,
    onUserActivity: resetInactivityTimer,
  );
}
