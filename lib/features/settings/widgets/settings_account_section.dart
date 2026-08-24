import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/widgets/app_section.dart';
import 'package:ficshelf/core/widgets/app_section_header.dart';
import 'package:ficshelf/features/settings/use_settings_controller.dart';
import 'package:ficshelf/features/settings/widgets/settings_tile.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

class SettingsAccountSection extends StatelessWidget {
  final SettingsControllerState controller;

  const SettingsAccountSection({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final user = controller.user;
    final isOnline = user?.isOnline == true;

    return AppSection(
      header: const AppSectionHeader(
        title: "Account",
        subtitle: "Profile details and data management",
      ),
      child: Column(
        children: [
          if (isOnline) ...[
            SettingsTile(
              isTop: true,
              leading: const Icon(Icons.email),
              title: 'Email',
              subtitle: user?.email ?? 'N/A',
            ),
            const SizedBox(height: 2),
          ],
          Row(
            children: [
              SettingsTile(
                isTop: user?.isOnline == false,
                padding: const .only(left: 8, right: 1),
                leading: const Icon(Icons.calendar_today),
                isRight: false,
                title: 'Registered',
                subtitle: user?.createdAt != null
                    ? DateFormat.yMMMd().format(user!.createdAt.toLocal())
                    : 'N/A',
                isLeft: true,
              ).expanded(),
              SettingsTile(
                padding: const .only(left: 1, right: 8),
                isTop: user?.isOnline == false,
                isLeft: false,
                leading: const Icon(Icons.numbers),
                title: 'Total Fics',
                subtitle: controller.ficCount.hasData ? controller.ficCount.data.toString() : "...",
                isRight: true,
                onTap: controller.onOpenWordCloud,
              ).expanded(),
            ],
          ),
          if (isOnline) ...[
            const SizedBox(height: 2),
            SettingsTile(
              leading: const Icon(Icons.cloud_sync),
              title: controller.autoSyncRunning ? 'Sync Manually' : 'Sync with Cloud',
              subtitle:
                  controller.syncError ??
                  (controller.lastSyncAt != null
                      ? 'Last sync: ${DateFormat.yMMMd().add_jm().format(controller.lastSyncAt!.toLocal())}'
                      : 'Never synced'),
              trailing: controller.isSyncing
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : null,
              disabled: !controller.isConnected,
              onTap: controller.isSyncing ? null : controller.onSyncNow,
            ),
            const SizedBox(height: 2),
            SettingsTile(
              leading: const Icon(Icons.lock_outline),
              title: 'Change Password',
              disabled: !controller.isConnected,
              onTap: controller.onChangePassword,
            ),
          ],
          const SizedBox(height: 2),
          SettingsTile(
            isBottom: true,
            leading: const Icon(Icons.logout),
            title: 'Log Out',
            onTap: controller.onLogout,
          ),
        ],
      ),
    );
  }
}
