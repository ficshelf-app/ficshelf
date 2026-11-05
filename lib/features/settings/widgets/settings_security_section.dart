import 'package:ficshelf/core/widgets/biometric_lock_switch.dart';
import 'package:ficshelf/features/settings/use_settings_controller.dart';
import 'package:ficshelf/features/settings/widgets/settings_list.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class SettingsSecuritySection extends StatelessWidget {
  const new({required this.controller, super.key});
  final SettingsControllerState controller;

  @override
  Widget build(BuildContext context) {
    return SettingsList(
      title: 'Security',
      rows: [
        SettingsRow(
          icon: M3EIcons.fingerprint,
          headline: 'Biometric Lock',
          supportingText: controller.biometricsAvailable ? 'Require on app open' : 'Not available',
          enabled: controller.biometricsAvailable,
          trailing: IgnorePointer(
            child: BiometricLockSwitch(
              value: controller.biometricsEnabled,
              onChanged: controller.biometricsAvailable ? controller.onBiometricsToggled : null,
            ),
          ),
          onTap: () {
            if (controller.biometricsAvailable) {
              controller.onBiometricsToggled(!controller.biometricsEnabled);
            }
          },
        ),
        SettingsRow(
          icon: M3EIcons.info_outline,
          headline: 'About',
          supportingText: 'Version 1.0.0',
          onTap: controller.onOpenAbout,
        ),
      ],
    );
  }
}
