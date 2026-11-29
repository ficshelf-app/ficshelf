import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/features/settings/use_data_controller.dart';
import 'package:ficshelf/features/settings/widgets/settings_list.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class SettingsDataSection extends HookWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = useDataController();
    final progress = controller.refreshProgress;
    return SettingsList(
      title: 'Data',
      rows: [
        SettingsRow(
          icon: M3EIcons.update,
          headline: 'Check for updates now',
          supportingText: switch (progress) {
            (:final checked, :final total) => 'Checked $checked of $total',
            null => 'Look for new chapters in ongoing fics',
          },
          trailing: switch (progress) {
            (:final checked, :final total) => M3EProgressIndicator.circular(
              value: total == 0 ? 0 : checked / total,
              size: AppIconSize.lg,
            ),
            null => null,
          },
          enabled: progress == null,
          onTap: controller.onCheckUpdates,
        ),
        if (controller.refreshStatus case final status?)
          SettingsRow(
            icon: M3EIcons.history,
            headline: 'Last check',
            supportingText: status,
            trailing: const SizedBox.shrink(),
            enabled: false,
            onTap: () {},
          ),
        SettingsRow(
          icon: M3EIcons.autorenew,
          headline: 'Check ongoing fics for updates',
          supportingText: 'Looks for new chapters in the background',
          trailing: IgnorePointer(
            child: M3ESwitch(
              value: controller.checkOngoingFics,
              onChanged: controller.onCheckOngoingFicsToggled,
            ),
          ),
          onTap: () => controller.onCheckOngoingFicsToggled(!controller.checkOngoingFics),
        ),
        if (controller.checkOngoingFics && defaultTargetPlatform == .android)
          SettingsRow(
            icon: M3EIcons.wifi,
            headline: 'Check on Wi-Fi only',
            supportingText: 'Skips the nightly check on mobile data',
            trailing: IgnorePointer(
              child: M3ESwitch(
                value: controller.refreshWifiOnly,
                onChanged: controller.onRefreshWifiOnlyToggled,
              ),
            ),
            onTap: () => controller.onRefreshWifiOnlyToggled(!controller.refreshWifiOnly),
          ),
        SettingsRow(
          icon: M3EIcons.file_download,
          headline: 'Export library',
          supportingText: 'Save fics and shelves to JSON',
          onTap: controller.onExportData,
        ),
        SettingsRow(
          icon: M3EIcons.file_upload,
          headline: 'Import library',
          supportingText: 'Restore from JSON file',
          onTap: controller.onImportData,
        ),
      ],
    );
  }
}
