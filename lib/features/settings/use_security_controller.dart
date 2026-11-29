import 'package:ficshelf/core/utils/settings.dart';
import 'package:ficshelf/injector.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

typedef SecurityControllerState = ({
  bool biometricsEnabled,
  bool biometricsAvailable,
  void Function(bool) onBiometricsToggled,
});

SecurityControllerState useSecurityController() {
  final settings = getIt<Settings>();
  final biometricsEnabled = useValueListenable(settings.biometricsEnabled);
  final biometricsAvailable = useValueListenable(settings.biometricsAvailable);

  final onBiometricsToggled = useCallback((bool value) {
    settings.biometricsEnabled.value = value;
  }, [settings]);

  return (
    biometricsEnabled: biometricsEnabled,
    biometricsAvailable: biometricsAvailable,
    onBiometricsToggled: onBiometricsToggled,
  );
}
