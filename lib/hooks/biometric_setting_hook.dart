import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:local_auth/local_auth.dart';
import 'package:global_state_hook/global_state_hook.dart';

class BiometricSetting {
  final bool isEnabled;
  final bool isAvailable;
  final void Function(bool) setEnabled;

  BiometricSetting({required this.isEnabled, required this.isAvailable, required this.setEnabled});
}

BiometricSetting useBiometricSetting() {
  final enabledResult = useGlobalState('biometric-enabled', false, persisted: true);
  final isAvailable = useState(false);
  final localAuth = useMemoized(() => LocalAuthentication());

  Future<void> checkAvailability() async {
    try {
      isAvailable.value =
          await localAuth.canCheckBiometrics &&
          (await localAuth.getAvailableBiometrics()).isNotEmpty;
    } catch (e) {
      isAvailable.value = false;
    }
  }

  useEffect(() {
    checkAvailability();
    return null;
  }, []);

  return BiometricSetting(
    isEnabled: enabledResult.value,
    isAvailable: isAvailable.value,
    setEnabled: (bool newValue) => enabledResult.value = newValue,
  );
}
