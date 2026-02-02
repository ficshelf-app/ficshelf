import 'package:ficshelf/components/branding_header.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/utils/settings.dart';
import 'package:ficshelf/utils/error_reporter.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:async';
import 'package:flutter_hooks/flutter_hooks.dart';

class BiometricGateScope extends InheritedWidget {
  final bool isUnlocked;

  const BiometricGateScope({super.key, required this.isUnlocked, required super.child});

  static bool of(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<BiometricGateScope>()?.isUnlocked ?? true;
  }

  @override
  bool updateShouldNotify(BiometricGateScope oldWidget) {
    return isUnlocked != oldWidget.isUnlocked;
  }
}

class BiometricGate extends HookWidget {
  final Widget child;

  const BiometricGate({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final settings = getIt<Settings>();
    final biometricsEnabled = useValueListenable(settings.biometricsEnabled);
    final errorReporter = getIt<ErrorReporter>();

    final isAuthenticated = useState(false);
    final isAuthenticating = useState(false);
    final lastActiveTime = useRef(DateTime.now());

    const inactivityTimeout = Duration(minutes: 5);

    void resetInactivityTimer() {
      lastActiveTime.value = DateTime.now();
    }

    void checkInactivity() {
      if (!biometricsEnabled || !isAuthenticated.value) return;

      final now = DateTime.now();
      if (now.difference(lastActiveTime.value) >= inactivityTimeout) {
        isAuthenticated.value = false;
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
      if (biometricsEnabled && !isAuthenticated.value) {
        authenticate();
      }
      return null;
    }, [biometricsEnabled, isAuthenticated.value]);

    useOnAppLifecycleStateChange((previous, current) {
      if (current == .resumed) {
        checkInactivity();
        if (biometricsEnabled && !isAuthenticated.value) {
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

    final bool isUnlocked = !biometricsEnabled || isAuthenticated.value;

    return BiometricGateScope(
      isUnlocked: isUnlocked,
      child: Listener(
        onPointerDown: (_) => resetInactivityTimer(),
        behavior: .translucent,
        child: Stack(
          children: [
            child,
            if (biometricsEnabled && !isAuthenticated.value)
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
                          label: Text(
                            isAuthenticating.value ? 'Authenticating...' : 'Authenticate',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
