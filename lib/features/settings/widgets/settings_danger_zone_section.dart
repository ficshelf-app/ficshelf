import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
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
    final typeScale = theme.typeScale;
    final user = controller.user;
    final isOnline = user?.isOnline == true;

    return AppSection(
      header: const AppSectionHeader(title: 'Danger Zone'),
      child: M3ECard(
        variant: M3ECardVariant.outlined,
        border: BorderSide(color: scheme.error.alphaPercent(35)),
        color: scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        padding: const .all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: .start,
          children: [
            Row(
              spacing: AppSpacing.sm,
              children: [
                Icon(M3EIcons.warning_amber_rounded, color: scheme.error, size: 20),
                Text(
                  'These actions are permanent.',
                  style: typeScale.bodySmall.copyWith(color: scheme.error, fontWeight: .w500),
                ).expanded(),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              mainAxisAlignment: .spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: .start,
                  children: [
                    Text(
                      'Clear Library',
                      style: typeScale.titleSmall.copyWith(
                        fontWeight: .w600,
                        color: scheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      'Delete all fics and shelves',
                      style: typeScale.bodySmall.copyWith(color: scheme.onSurfaceVariant),
                    ),
                  ],
                ).expanded(),
                const SizedBox(width: AppSpacing.sm),
                M3EButton(
                  style: M3EButtonStyle.tonal,
                  size: M3EButtonSize.xs,
                  decoration: M3EButtonDecoration(
                    backgroundColor: WidgetStatePropertyAll(scheme.errorContainer),
                    foregroundColor: WidgetStatePropertyAll(scheme.onErrorContainer),
                  ),
                  onPressed: controller.onDeleteAllData,
                  child: const Text('Delete All'),
                ),
              ],
            ),
            if (isOnline || user?.isOffline == true) ...[
              const SizedBox(height: AppSpacing.md),
              M3EDivider(color: scheme.outlineVariant.alphaPercent(40)),
              const SizedBox(height: AppSpacing.md),
              Row(
                mainAxisAlignment: .spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: .start,
                    children: [
                      Text(
                        isOnline ? 'Delete Account' : 'Reset Guest Data',
                        style: typeScale.titleSmall.copyWith(
                          fontWeight: .w600,
                          color: scheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        isOnline ? 'Delete account and synced fics' : 'Wipe local data',
                        style: typeScale.bodySmall.copyWith(color: scheme.onSurfaceVariant),
                      ),
                    ],
                  ).expanded(),
                  const SizedBox(width: AppSpacing.sm),
                  M3EButton(
                    style: M3EButtonStyle.tonal,
                    size: M3EButtonSize.xs,
                    decoration: M3EButtonDecoration(
                      backgroundColor: WidgetStatePropertyAll(scheme.errorContainer),
                      foregroundColor: WidgetStatePropertyAll(scheme.onErrorContainer),
                    ),
                    onPressed: (isOnline && !controller.isConnected)
                        ? null
                        : controller.onDeleteAccount,
                    child: Text(isOnline ? 'Delete' : 'Reset'),
                  ),
                ],
              ),
            ],
          ],
        ),
      ).paddingSymmetric(horizontal: AppSpacing.sm),
    );
  }
}
