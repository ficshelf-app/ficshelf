import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/widgets/app_section.dart';
import 'package:ficshelf/core/widgets/app_section_header.dart';
import 'package:ficshelf/features/settings/use_settings_controller.dart';
import 'package:ficshelf/features/settings/widgets/settings_tile.dart';
import 'package:material_ui/material_ui.dart';

class SettingsIntegrationsSection extends StatelessWidget {
  final SettingsControllerState controller;

  const SettingsIntegrationsSection({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final configuredTone = context.semanticColors.finished;

    return AppSection(
      header: const AppSectionHeader(
        title: "Integrations",
        subtitle: "Reading apps and share destinations",
      ),
      child: Column(
        children: [
          SettingsTile(
            isTop: true,
            leading: const Icon(Icons.cloud_upload_rounded),
            title: 'BookFusion',
            subtitle: controller.hasBookFusionApiKey ? 'API key saved' : 'Add API key',
            trailing: Icon(
              controller.hasBookFusionApiKey
                  ? Icons.check_circle_rounded
                  : Icons.chevron_right_rounded,
              color: controller.hasBookFusionApiKey
                  ? configuredTone.color
                  : context.onSurfaceVariant,
            ),
            onTap: controller.onOpenBookFusionSettings,
          ),
          const SizedBox(height: 2),
          SettingsTile(
            isBottom: true,
            leading: const Icon(Icons.key_rounded),
            title: 'AO3 Session',
            subtitle: controller.hasAo3SessionToken ? 'Session token saved' : 'Add session token',
            trailing: Icon(
              controller.hasAo3SessionToken
                  ? Icons.check_circle_rounded
                  : Icons.chevron_right_rounded,
              color: controller.hasAo3SessionToken
                  ? configuredTone.color
                  : context.onSurfaceVariant,
            ),
            onTap: controller.onOpenAo3Settings,
          ),
        ],
      ),
    );
  }
}
