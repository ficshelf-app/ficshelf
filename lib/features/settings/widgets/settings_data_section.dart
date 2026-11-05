import 'package:ficshelf/features/settings/use_settings_controller.dart';
import 'package:ficshelf/features/settings/widgets/settings_list.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class SettingsDataSection extends StatelessWidget {
  const new({required this.controller, super.key});
  final SettingsControllerState controller;

  @override
  Widget build(BuildContext context) {
    return SettingsList(
      title: 'Data',
      rows: [
        SettingsRow(
          icon: M3EIcons.file_download,
          headline: 'Export Library',
          supportingText: 'Save fics and shelves to JSON',
          onTap: controller.onExportData,
        ),
        SettingsRow(
          icon: M3EIcons.file_upload,
          headline: 'Import Library',
          supportingText: 'Restore from JSON file',
          onTap: controller.onImportData,
        ),
      ],
    );
  }
}
