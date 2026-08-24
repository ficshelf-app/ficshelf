import 'package:auto_route/auto_route.dart';
import 'package:ficshelf/core/widgets/shell_drawer.dart';
import 'package:ficshelf/features/settings/use_settings_controller.dart';
import 'package:ficshelf/features/settings/widgets/settings_account_section.dart';
import 'package:ficshelf/features/settings/widgets/settings_danger_zone_section.dart';
import 'package:ficshelf/features/settings/widgets/settings_general_section.dart';
import 'package:ficshelf/features/settings/widgets/settings_integrations_section.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

@RoutePage()
class SettingsScreen extends HookWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = useSettingsController();

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: const ShellDrawerButton(),
        title: const Text('Settings'),
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: .stretch,
          children: AnimateList(
            interval: 100.ms,
            effects: [
              const FadeEffect(duration: Duration(milliseconds: 400)),
              const SlideEffect(begin: Offset(0, 0.05), curve: Curves.easeOutQuad),
            ],
            children: [
              SettingsGeneralSection(controller: controller),
              SettingsAccountSection(controller: controller),
              SettingsIntegrationsSection(controller: controller),
              SettingsDangerZoneSection(controller: controller),
              const SizedBox(height: 120),
            ],
          ),
        ),
      ),
    );
  }
}
