import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficfetch/ficfetch.dart' show ffnScrapeChapterLimit;
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/features/settings/use_integrations_controller.dart';
import 'package:ficshelf/features/settings/widgets/settings_list.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class SettingsIntegrationsSection extends HookWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = useIntegrationsController();
    return SettingsList(
      title: 'Integrations',
      rows: [
        SettingsRow(
          icon: M3EIcons.cloud_upload,
          headline: 'BookFusion',
          supportingText: 'Upload EPUBs to BookFusion',
          trailing: _ConfiguredStatus(isSet: controller.hasBookFusionApiKey),
          onTap: controller.onOpenBookFusionSettings,
        ),
        SettingsRow(
          icon: M3EIcons.vpn_key,
          headline: 'AO3',
          supportingText: 'Session token for restricted works',
          trailing: _ConfiguredStatus(isSet: controller.hasAo3SessionToken),
          onTap: controller.onOpenAo3Settings,
        ),
        if (!kIsWeb)
          SettingsRow(
            icon: M3EIcons.menu_book,
            headline: 'FanFiction.net',
            supportingText: 'Download stories over $ffnScrapeChapterLimit chapters',
            trailing: _ConfiguredStatus(isSet: controller.hasFfnSession),
            onTap: controller.onOpenFfnSettings,
          ),
        SettingsRow(
          icon: M3EIcons.cloud_download,
          headline: 'FicHub',
          supportingText: controller.raceSources
              ? 'Also asks FicHub about every link you add'
              : 'Asks FicHub only when other sources fail',
          trailing: IgnorePointer(
            child: M3ESwitch(
              value: controller.fichubEnabled,
              onChanged: controller.onFichubToggled,
            ),
          ),
          onTap: () => controller.onFichubToggled(!controller.fichubEnabled),
        ),
        SettingsRow(
          icon: M3EIcons.bolt,
          headline: 'Fetch from all sources at once',
          supportingText: controller.raceSources
              ? 'Fastest. Uses whichever source answers first'
              : 'Slower. Tries one source at a time, moving on only if it fails',
          trailing: IgnorePointer(
            child: M3ESwitch(
              value: controller.raceSources,
              onChanged: controller.onRaceSourcesToggled,
            ),
          ),
          onTap: () => controller.onRaceSourcesToggled(!controller.raceSources),
        ),
      ],
    );
  }
}

class _ConfiguredStatus extends StatelessWidget {
  const new({required this.isSet});
  final bool isSet;

  @override
  Widget build(BuildContext context) {
    final theme = M3ETheme.of(context);
    final scheme = theme.colorScheme;

    return Row(
      mainAxisSize: .min,
      spacing: AppSpacing.xs,
      children: [
        if (isSet)
          Icon(M3EIcons.check_circle, size: AppIconSize.md, color: scheme.success)
        else
          Text(
            'Not set',
            style: theme.typeScale.labelMedium.copyWith(
              color: scheme.onSurfaceVariant.alphaPercent(70),
            ),
          ),
        const Icon(M3EIcons.chevron_right, size: AppIconSize.md),
      ],
    );
  }
}
