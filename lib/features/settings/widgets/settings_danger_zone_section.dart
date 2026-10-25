import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/utils/destructive_style.dart';
import 'package:ficshelf/core/widgets/app_section.dart';
import 'package:ficshelf/core/widgets/app_section_header.dart';
import 'package:ficshelf/features/settings/use_settings_controller.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class SettingsDangerZoneSection extends StatelessWidget {
  const new({required this.controller, super.key});
  final SettingsControllerState controller;

  @override
  Widget build(BuildContext context) {
    final theme = M3ETheme.of(context);
    final scheme = theme.colorScheme;
    final user = controller.user;
    final isOnline = user?.isOnline == true;
    final accountRow = user == null || !(isOnline || user.isOffline)
        ? null
        : (
            headline: isOnline ? 'Delete Account' : 'Reset Local Data',
            supporting: isOnline ? 'Delete account and synced fics' : 'Wipe local data',
            label: isOnline ? 'Delete' : 'Reset',
            onPressed: (isOnline && !controller.isConnected) ? null : controller.onDeleteAccount,
          );
    final rows = [
      (
        headline: 'Clear Library',
        supporting: 'Delete all fics and shelves',
        label: 'Delete All',
        onPressed: controller.onDeleteAllData,
      ),
      ?accountRow,
    ];

    return AppSection(
      header: const AppSectionHeader(title: 'Danger Zone'),
      child: Column(
        crossAxisAlignment: .stretch,
        spacing: AppSpacing.sm,
        children: [
          Row(
            spacing: AppSpacing.sm,
            children: [
              Icon(M3EIcons.warning_amber_rounded, color: scheme.error, size: AppIconSize.md),
              Text(
                'These actions are permanent.',
                style: theme.typeScale.bodySmall.copyWith(color: scheme.error, fontWeight: .w500),
              ).expanded(),
            ],
          ).paddingHorizontal(AppSpacing.lg),
          M3EList(
            itemCount: rows.length,
            color: scheme.surfaceContainerLow,
            innerRadius: AppRadius.cornerJoin,
            margin: const .symmetric(horizontal: AppSpacing.sm),
            padding: const .symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.xs),
            itemBuilder: (context, index) {
              final row = rows[index];
              return M3EListItem(
                headline: row.headline,
                supportingText: row.supporting,
                trailing: M3EButton(
                  style: .tonal,
                  size: .xs,
                  decoration: destructiveTonal(scheme),
                  onPressed: row.onPressed,
                  child: Text(row.label),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
