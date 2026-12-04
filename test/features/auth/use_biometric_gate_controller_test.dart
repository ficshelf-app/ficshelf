import 'package:ficshelf/core/utils/settings.dart';
import 'package:ficshelf/features/auth/use_biometric_gate_controller.dart';
import 'package:ficshelf/injector.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/test_harness.dart';

class _DecliningLocalAuthentication extends TestLocalAuthentication {
  new() : super(true);

  @override
  Future<bool> authenticate({
    required String localizedReason,
    Iterable<Object> authMessages = const [],
    bool biometricOnly = false,
    bool sensitiveTransaction = true,
    bool persistAcrossBackgrounding = false,
  }) async => false;
}

class _Probe extends HookWidget {
  const new(this.onBuild);

  final ValueChanged<BiometricGateControllerState> onBuild;

  @override
  Widget build(BuildContext context) {
    onBuild(useBiometricGateController());
    return const SizedBox();
  }
}

void main() {
  late Settings settings;

  setUp(() {
    settings = Settings(
      localAuth: _DecliningLocalAuthentication(),
      secureStore: TestSecureSettingsStore(),
    );
    getIt.registerSingleton<Settings>(settings);
  });

  tearDown(() => getIt.reset());

  testWidgets('locks while foregrounded when the app is locked elsewhere', (tester) async {
    settings.biometricsEnabled.value = true;
    settings.isUnlocked.value = true;

    late BiometricGateControllerState state;
    await tester.pumpWidget(_Probe((s) => state = s));
    expect(state.isLocked, isFalse);

    settings.isUnlocked.value = false;
    await tester.pump();

    expect(state.isLocked, isTrue);
  });
}
