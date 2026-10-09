import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/features/settings/use_settings_controller.dart';
import 'package:intl/intl.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class SettingsAccountHero extends StatelessWidget {
  final SettingsControllerState controller;

  const SettingsAccountHero({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final theme = M3ETheme.of(context);
    final scheme = theme.colorScheme;
    final typeScale = theme.typeScale;
    final user = controller.user;
    final isOnline = user?.isOnline == true;

    final emailInitial = (user?.email != null && user!.email.isNotEmpty)
        ? user.email[0].toUpperCase()
        : null;

    return M3ECard(
      variant: M3ECardVariant.filled,
      color: scheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      padding: const .fromLTRB(AppSpacing.md, AppSpacing.md, AppSpacing.md, AppSpacing.xs),
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          Row(
            spacing: AppSpacing.md,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(color: scheme.primaryContainer, shape: BoxShape.circle),
                alignment: Alignment.center,
                child: emailInitial != null
                    ? Text(
                        emailInitial,
                        style: typeScale.titleLarge.copyWith(
                          color: scheme.onPrimaryContainer,
                          fontWeight: .bold,
                        ),
                      )
                    : Icon(M3EIcons.person_outline, color: scheme.onPrimaryContainer, size: 26),
              ),
              Column(
                crossAxisAlignment: .start,
                children: [
                  Text(
                    isOnline ? (user?.email ?? 'Account') : 'Local Library',
                    style: typeScale.titleMedium.copyWith(
                      fontWeight: .bold,
                      color: scheme.onSurface,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    isOnline ? 'Cloud Account' : 'Offline Mode',
                    style: typeScale.bodySmall.copyWith(color: scheme.onSurfaceVariant),
                  ),
                ],
              ).expanded(),
              M3EChip(
                label: controller.ficCount.hasData
                    ? '${controller.ficCount.data} fics'
                    : '... fics',
                leading: const Icon(M3EIcons.auto_stories, size: 16),
                type: M3EChipType.assist,
                onPressed: controller.onOpenWordCloud,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          if (isOnline) ...[
            Material(
              color: scheme.surfaceContainerHigh.alphaPercent(55),
              borderRadius: BorderRadius.circular(AppRadius.md),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                borderRadius: BorderRadius.circular(AppRadius.md),
                onTap: (controller.isConnected && !controller.isSyncing)
                    ? controller.onSyncNow
                    : null,
                child: Padding(
                  padding: const .symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
                  child: Row(
                    children: [
                      _buildSyncIcon(scheme),
                      const SizedBox(width: AppSpacing.sm),
                      Column(
                        crossAxisAlignment: .start,
                        children: [
                          Text(
                            _buildSyncTitle(),
                            style: typeScale.labelMedium.copyWith(
                              fontWeight: .w600,
                              color: scheme.onSurface,
                            ),
                          ),
                          Text(
                            _buildSyncSubtitle(),
                            style: typeScale.bodySmall.copyWith(
                              color: controller.syncError != null
                                  ? scheme.error
                                  : scheme.onSurfaceVariant,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ).expanded(),
                      const SizedBox(width: AppSpacing.sm),
                      if (controller.isSyncing)
                        const SizedBox(
                          width: 20,
                          height: 20,
                          child: M3EProgressIndicator.circular(),
                        )
                      else
                        Icon(
                          M3EIcons.sync,
                          size: 18,
                          color: controller.isConnected
                              ? scheme.primary
                              : scheme.onSurfaceVariant.alphaPercent(38),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ] else ...[
            Container(
              padding: const .symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerHigh.alphaPercent(55),
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: Row(
                children: [
                  Icon(M3EIcons.info_outline, color: scheme.primary, size: 20),
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    'Stored locally on this device.',
                    style: typeScale.bodySmall.copyWith(color: scheme.onSurfaceVariant),
                  ).expanded(),
                ],
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.sm),
          M3EDivider(color: scheme.outlineVariant.alphaPercent(35)),
          const SizedBox(height: AppSpacing.xs),
          Row(
            mainAxisAlignment: .spaceBetween,
            children: [
              if (isOnline)
                M3EButton.icon(
                  style: M3EButtonStyle.text,
                  size: M3EButtonSize.xs,
                  onPressed: controller.isConnected ? controller.onChangePassword : null,
                  icon: const Icon(M3EIcons.lock_reset, size: 16),
                  label: const Text('Password'),
                )
              else
                const SizedBox.shrink(),
              M3EButton.icon(
                style: M3EButtonStyle.text,
                size: M3EButtonSize.xs,
                onPressed: controller.onLogout,
                icon: const Icon(M3EIcons.logout, size: 16),
                label: Text(user?.isOffline == true ? 'Exit Guest' : 'Sign Out'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSyncIcon(M3EColorScheme scheme) {
    if (!controller.isConnected) {
      return Icon(M3EIcons.cloud_off, size: 20, color: scheme.onSurfaceVariant);
    }
    if (controller.syncError != null) {
      return Icon(M3EIcons.sync_problem, size: 20, color: scheme.error);
    }
    if (controller.isSyncing) {
      return Icon(M3EIcons.sync, size: 20, color: scheme.primary);
    }
    return Icon(M3EIcons.cloud_done, size: 20, color: scheme.success);
  }

  String _buildSyncTitle() {
    if (!controller.isConnected) return 'Offline';
    if (controller.syncError != null) return 'Sync Error';
    if (controller.isSyncing) return 'Syncing...';
    return controller.autoSyncRunning ? 'Cloud Sync Active' : 'Cloud Sync';
  }

  String _buildSyncSubtitle() {
    if (controller.syncError != null) return controller.syncError!;
    if (!controller.isConnected) return 'Connect to sync';
    if (controller.lastSyncAt != null) {
      return 'Last synced ${DateFormat.yMMMd().add_jm().format(controller.lastSyncAt!.toLocal())}';
    }
    return 'Never synced';
  }
}
