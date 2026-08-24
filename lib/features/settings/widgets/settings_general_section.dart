import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/widgets/app_section.dart';
import 'package:ficshelf/core/widgets/app_section_header.dart';
import 'package:ficshelf/features/settings/use_settings_controller.dart';
import 'package:ficshelf/features/settings/widgets/settings_tile.dart';
import 'package:material_ui/material_ui.dart';

class SettingsGeneralSection extends StatelessWidget {
  final SettingsControllerState controller;

  const SettingsGeneralSection({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    return AppSection(
      header: const AppSectionHeader(title: "General", subtitle: "App appearance and information"),
      child: Column(
        children: [
          SettingsTile(
            isTop: true,
            leading: const Icon(Icons.info_outline),
            title: 'About FicShelf',
            onTap: controller.onOpenAbout,
          ),
          const SizedBox(height: 2),
          SettingsTile(
            leading: const Icon(Icons.fingerprint),
            title: 'Fingerprint Lock',
            subtitle: 'Lock the app on startup',
            trailing: Switch(
              value: controller.biometricsEnabled,
              onChanged: controller.biometricsAvailable
                  ? (bool value) => controller.onBiometricsToggled(value)
                  : null,
            ),
            onTap: controller.biometricsAvailable
                ? () => controller.onBiometricsToggled(!controller.biometricsEnabled)
                : null,
          ),
          const SizedBox(height: 2),
          Row(
            children: [
              SettingsTile(
                isRight: false,
                isBottom: true,
                padding: const .only(left: 8, right: 1),
                leading: const Icon(Icons.upload),
                title: 'Import Data',
                subtitle: 'Import user data',
                onTap: controller.onImportData,
              ).expanded(),
              SettingsTile(
                isLeft: false,
                isBottom: true,
                padding: const .only(left: 1, right: 8),
                leading: const Icon(Icons.download),
                title: 'Export Data',
                subtitle: 'Export user data',
                onTap: controller.onExportData,
              ).expanded(),
            ],
          ),
        ],
      ),
    );
  }
}
