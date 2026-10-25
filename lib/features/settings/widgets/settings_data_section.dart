import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/widgets/app_section.dart';
import 'package:ficshelf/core/widgets/app_section_header.dart';
import 'package:ficshelf/features/settings/use_settings_controller.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class SettingsDataSection extends StatelessWidget {
  const new({required this.controller, super.key});
  final SettingsControllerState controller;

  @override
  Widget build(BuildContext context) {
    final scheme = M3ETheme.of(context).colorScheme;

    return AppSection(
      header: const AppSectionHeader(title: 'Data'),
      child: M3EList(
        margin: const .symmetric(horizontal: AppSpacing.sm),
        color: scheme.surfaceContainerLow,
        itemCount: 2,
        onTap: (index) {
          switch (index) {
            case 0:
              controller.onExportData();
            case 1:
              controller.onImportData();
          }
        },
        itemBuilder: (context, index) {
          switch (index) {
            case 0:
              return const M3EListItem(
                leading: Icon(M3EIcons.file_download),
                headline: 'Export Library',
                supportingText: 'Save fics and shelves to JSON',
                trailing: Icon(M3EIcons.chevron_right, size: AppIconSize.md),
              );
            case 1:
            default:
              return const M3EListItem(
                leading: Icon(M3EIcons.file_upload),
                headline: 'Import Library',
                supportingText: 'Restore from JSON file',
                trailing: Icon(M3EIcons.chevron_right, size: AppIconSize.md),
              );
          }
        },
      ),
    );
  }
}
