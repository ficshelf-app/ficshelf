import 'package:auto_route/auto_route.dart';
import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/utils/responsive.dart';
import 'package:ficshelf/core/widgets/shell_drawer.dart';
import 'package:ficshelf/features/settings/widgets/settings_account_hero.dart';
import 'package:ficshelf/features/settings/widgets/settings_danger_zone_section.dart';
import 'package:ficshelf/features/settings/widgets/settings_data_section.dart';
import 'package:ficshelf/features/settings/widgets/settings_integrations_section.dart';
import 'package:ficshelf/features/settings/widgets/settings_security_section.dart';
import 'package:ficshelf/features/settings/widgets/settings_two_column.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

@RoutePage()
class SettingsScreen extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final appBar = M3EAppBar.top(
      leading: shellDrawerLeading(context),
      title: const Text('Settings'),
    );
    if (isWide(context)) {
      return Scaffold(appBar: appBar, body: const SettingsTwoColumn());
    }
    return Scaffold(
      appBar: appBar,
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: .stretch,
          spacing: AppSpacing.md,
          children: [
            const SettingsAccountHero().paddingSymmetric(horizontal: AppSpacing.sm),
            const SettingsIntegrationsSection(),
            const SettingsDataSection(),
            const SettingsSecuritySection(),
            const SettingsDangerZoneSection(),
            SizedBox(height: AppChrome.shellScrollClearance(context)),
          ],
        ),
      ),
    );
  }
}
