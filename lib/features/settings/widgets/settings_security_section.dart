import 'package:auto_route/auto_route.dart';
import 'package:ficshelf/core/app_info.dart';
import 'package:ficshelf/core/utils/settings.dart';
import 'package:ficshelf/core/widgets/biometric_lock_switch.dart';
import 'package:ficshelf/features/settings/widgets/settings_list.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/router.gr.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class SettingsSecuritySection extends HookWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = getIt<Settings>();
    final enabled = useValueListenable(settings.biometricsEnabled);
    final available = useValueListenable(settings.biometricsAvailable);

    void toggle(bool value) => settings.biometricsEnabled.value = value;

    return SettingsList(
      title: 'Security',
      rows: [
        SettingsRow(
          icon: M3EIcons.fingerprint,
          headline: 'Biometric lock',
          supportingText: available ? 'Require on app open' : 'Not available',
          enabled: available,
          trailing: IgnorePointer(
            child: BiometricLockSwitch(value: enabled, onChanged: available ? toggle : null),
          ),
          onTap: () {
            if (available) toggle(!enabled);
          },
        ),
        SettingsRow(
          icon: M3EIcons.info_outline,
          headline: 'About',
          supportingText: 'Version $appVersion',
          onTap: () => context.navigateTo(const AboutRoute()),
        ),
      ],
    );
  }
}
