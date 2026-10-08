import 'package:auto_route/auto_route.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/widgets/shell_drawer.dart';
import 'package:ficshelf/features/settings/use_settings_controller.dart';
import 'package:ficshelf/features/settings/widgets/settings_account_hero.dart';
import 'package:ficshelf/features/settings/widgets/settings_danger_zone_section.dart';
import 'package:ficshelf/features/settings/widgets/settings_data_section.dart';
import 'package:ficshelf/features/settings/widgets/settings_integrations_section.dart';
import 'package:ficshelf/features/settings/widgets/settings_security_section.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

@RoutePage()
class SettingsScreen extends HookWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = useSettingsController();

    return Scaffold(
      appBar: const M3EAppBar.top(
        automaticallyImplyLeading: false,
        leading: ShellDrawerButton(),
        title: Text('Settings'),
      ),
      body: SingleChildScrollView(
        padding: const .symmetric(horizontal: AppSpacing.md),
        child: Column(
          crossAxisAlignment: .stretch,
          children: [
            const SizedBox(height: AppSpacing.sm),
            SettingsAccountHero(controller: controller),
            const SizedBox(height: AppSpacing.md),
            SettingsIntegrationsSection(controller: controller),
            const SizedBox(height: AppSpacing.md),
            SettingsDataSection(controller: controller),
            const SizedBox(height: AppSpacing.md),
            SettingsSecuritySection(controller: controller),
            const SizedBox(height: AppSpacing.md),
            SettingsDangerZoneSection(controller: controller),
            const SizedBox(height: 100),
          ],
        ),
      ),
    );
  }
}
