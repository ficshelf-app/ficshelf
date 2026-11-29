import 'package:auto_route/auto_route.dart';
import 'package:ficshelf/core/app_info.dart';
import 'package:ficshelf/core/widgets/biometric_lock_switch.dart';
import 'package:ficshelf/features/settings/use_security_controller.dart';
import 'package:ficshelf/features/settings/widgets/settings_list.dart';
import 'package:ficshelf/router.gr.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class SettingsSecuritySection extends HookWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final (
      biometricsEnabled: enabled,
      biometricsAvailable: available,
      onBiometricsToggled: toggle,
    ) = useSecurityController();

    return SettingsList(
      title: 'Security',
      rows: [
        SettingsRow.toggle(
          icon: M3EIcons.fingerprint,
          headline: 'Biometric lock',
          supportingText: available ? 'Require on app open' : 'Not available',
          value: enabled,
          onChanged: available ? toggle : null,
          switchBuilder: (value, onChanged) =>
              BiometricLockSwitch(value: value, onChanged: onChanged),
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
