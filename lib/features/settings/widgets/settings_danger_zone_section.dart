import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/widgets/app_section.dart';
import 'package:ficshelf/core/widgets/app_section_header.dart';
import 'package:ficshelf/features/settings/use_settings_controller.dart';
import 'package:ficshelf/features/settings/widgets/settings_tile.dart';
import 'package:material_ui/material_ui.dart';

class SettingsDangerZoneSection extends StatelessWidget {
  final SettingsControllerState controller;

  const SettingsDangerZoneSection({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final user = controller.user;

    return AppSection(
      header: const AppSectionHeader(title: "Danger Zone", subtitle: "Destructive actions"),
      child: Column(
        children: [
          Row(
            children: [
              if (user?.isOnline == true)
                SettingsTile(
                  isTop: true,
                  isBottom: true,
                  isRight: false,
                  padding: const .only(left: 8, right: 1),
                  leading: Icon(Icons.delete_sweep, color: context.error),
                  title: 'Delete All Data',
                  subtitle: 'Delete all fics',
                  onTap: controller.onDeleteAllData,
                ).expanded(),
              SettingsTile(
                isTop: true,
                isBottom: true,
                isLeft: user?.isOnline != true,
                padding: .only(left: user?.isOnline != true ? 8 : 1, right: 8),
                leading: Icon(Icons.person_remove, color: context.error),
                title: 'Delete Account',
                subtitle: 'Delete account',
                disabled: user?.isOnline == true && !controller.isConnected,
                onTap: controller.onDeleteAccount,
              ).expanded(),
            ],
          ),
        ],
      ),
    );
  }
}
