import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/widgets/app_section.dart';
import 'package:ficshelf/core/widgets/app_section_header.dart';
import 'package:ficshelf/features/settings/use_settings_controller.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class SettingsSecuritySection extends StatelessWidget {
  const new({required this.controller, super.key});
  final SettingsControllerState controller;

  @override
  Widget build(BuildContext context) {
    final scheme = M3ETheme.of(context).colorScheme;

    return AppSection(
      header: const AppSectionHeader(title: 'Security'),
      child: M3EList(
        margin: const .symmetric(horizontal: AppSpacing.sm),
        color: scheme.surfaceContainerLow,
        itemCount: 2,
        onTap: (index) {
          switch (index) {
            case 0:
              if (controller.biometricsAvailable) {
                controller.onBiometricsToggled(!controller.biometricsEnabled);
              }
            case 1:
              controller.onOpenAbout();
          }
        },
        itemBuilder: (context, index) {
          switch (index) {
            case 0:
              return M3EListItem(
                leading: const Icon(M3EIcons.fingerprint),
                headline: 'Biometric Lock',
                supportingText: controller.biometricsAvailable
                    ? 'Require on app open'
                    : 'Not available',
                trailing: IgnorePointer(
                  child: M3ESwitch(
                    value: controller.biometricsEnabled,
                    onChanged: controller.biometricsAvailable
                        ? controller.onBiometricsToggled
                        : null,
                    selectedIcon: const Icon(M3EIcons.lock, size: 14),
                    unselectedIcon: const Icon(M3EIcons.lock_open, size: 14),
                  ),
                ),
                enabled: controller.biometricsAvailable,
              );
            case 1:
            default:
              return const M3EListItem(
                leading: Icon(M3EIcons.info_outline),
                headline: 'About',
                supportingText: 'Version 1.0.0',
                trailing: Icon(M3EIcons.chevron_right, size: 20),
              );
          }
        },
      ),
    );
  }
}
