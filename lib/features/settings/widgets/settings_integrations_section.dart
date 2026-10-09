import 'package:awesome_extensions/awesome_extensions_flutter.dart';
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
    final theme = M3ETheme.of(context);
    final scheme = theme.colorScheme;
    final typeScale = theme.typeScale;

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
                leading: const Icon(M3EIcons.cloud_upload),
                headline: 'BookFusion',
                supportingText: 'Upload EPUBs to BookFusion',
                trailing: Row(
                  mainAxisSize: .min,
                  children: [
                    if (controller.hasBookFusionApiKey) ...[
                      Icon(M3EIcons.check_circle, size: 16, color: scheme.success),
                      const SizedBox(width: AppSpacing.xs),
                      Text(
                        'Connected',
                        style: typeScale.labelMedium.copyWith(
                          color: scheme.success,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ] else
                      Text(
                        'Not set',
                        style: typeScale.labelMedium.copyWith(
                          color: scheme.onSurfaceVariant.alphaPercent(70),
                        ),
                      ),
                    const SizedBox(width: AppSpacing.xs),
                    const Icon(M3EIcons.chevron_right, size: 20),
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
                  mainAxisSize: .min,
                  children: [
                    if (controller.hasAo3SessionToken) ...[
                      Icon(M3EIcons.check_circle, size: 16, color: scheme.success),
                      const SizedBox(width: AppSpacing.xs),
                      Text(
                        'Connected',
                        style: typeScale.labelMedium.copyWith(
                          color: scheme.success,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ] else
                      Text(
                        'Not set',
                        style: typeScale.labelMedium.copyWith(
                          color: scheme.onSurfaceVariant.alphaPercent(70),
                        ),
                      ),
                    const SizedBox(width: AppSpacing.xs),
                    const Icon(M3EIcons.chevron_right, size: 20),
                  ],
                ),
              );
          }
        },
      ),
    );
  }
}
