import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/widgets/app_section.dart';
import 'package:ficshelf/core/widgets/app_section_header.dart';
import 'package:ficshelf/features/settings/use_settings_controller.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class SettingsIntegrationsSection extends StatelessWidget {
  final SettingsControllerState controller;

  const SettingsIntegrationsSection({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final scheme = M3ETheme.of(context).colorScheme;

    return AppSection(
      header: const AppSectionHeader(title: 'Integrations'),
      child: M3EList(
        color: scheme.surfaceContainerLow,
        itemCount: 2,
        onTap: (index) {
          switch (index) {
            case 0:
              controller.onOpenBookFusionSettings();
            case 1:
              controller.onOpenAo3Settings();
          }
        },
        itemBuilder: (context, index) {
          switch (index) {
            case 0:
              return M3EListItem(
                leading: const Icon(M3EIcons.menu_book),
                headline: 'BookFusion',
                supportingText: 'Upload EPUBs to BookFusion',
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: AppSpacing.xs,
                  children: [
                    IgnorePointer(
                      child: controller.hasBookFusionApiKey
                          ? M3EChip(
                              label: 'Connected',
                              leading: Icon(M3EIcons.check_circle, size: 14, color: scheme.success),
                              type: M3EChipType.filter,
                              selected: true,
                            )
                          : const M3EChip(label: 'Not set', type: M3EChipType.assist),
                    ),
                    const Icon(M3EIcons.chevron_right, size: 18),
                  ],
                ),
              );
            case 1:
            default:
              return M3EListItem(
                leading: const Icon(M3EIcons.vpn_key),
                headline: 'AO3',
                supportingText: 'Session token for restricted works',
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: AppSpacing.xs,
                  children: [
                    IgnorePointer(
                      child: controller.hasAo3SessionToken
                          ? M3EChip(
                              label: 'Active',
                              leading: Icon(M3EIcons.check_circle, size: 14, color: scheme.success),
                              type: M3EChipType.filter,
                              selected: true,
                            )
                          : const M3EChip(label: 'Not set', type: M3EChipType.assist),
                    ),
                    const Icon(M3EIcons.chevron_right, size: 18),
                  ],
                ),
              );
          }
        },
      ),
    );
  }
}
