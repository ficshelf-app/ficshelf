import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/widgets/app_section.dart';
import 'package:ficshelf/core/widgets/app_section_header.dart';
import 'package:ficshelf/features/settings/widgets/settings_account_hero.dart';
import 'package:ficshelf/features/settings/widgets/settings_danger_zone_section.dart';
import 'package:ficshelf/features/settings/widgets/settings_data_section.dart';
import 'package:ficshelf/features/settings/widgets/settings_integrations_section.dart';
import 'package:ficshelf/features/settings/widgets/settings_security_section.dart';
import 'package:material_ui/material_ui.dart';

/// Sections flow into two balanced columns with matching section headers.
class SettingsTwoColumn extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: .topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1120),
        child: SingleChildScrollView(
          padding: .fromLTRB(
            AppSpacing.sm,
            0,
            AppSpacing.sm,
            AppChrome.shellScrollClearance(context),
          ),
          child: Row(
            crossAxisAlignment: .start,
            spacing: AppSpacing.md,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: .stretch,
                  spacing: AppSpacing.md,
                  children: [
                    AppSection(
                      header: const AppSectionHeader(title: 'Account'),
                      child: const SettingsAccountHero().paddingSymmetric(
                        horizontal: AppSpacing.sm,
                      ),
                    ),
                    const SettingsIntegrationsSection(),
                    const SettingsSecuritySection(),
                  ],
                ),
              ),
              const Expanded(
                child: Column(
                  crossAxisAlignment: .stretch,
                  spacing: AppSpacing.md,
                  children: [SettingsDataSection(), SettingsDangerZoneSection()],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
