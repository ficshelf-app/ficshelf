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
    final hasError = isOnline && controller.syncError != null;

    final (surface, onSurface, seal, onSeal, sealIcon) = switch ((
      isOnline,
      controller.isConnected,
      hasError,
    )) {
      (true, _, true) => (
        scheme.errorContainer,
        scheme.onErrorContainer,
        scheme.error,
        scheme.onError,
        M3EIcons.sync_problem,
      ),
      (true, true, _) => (
        Color.alphaBlend(scheme.success.alphaPercent(28), scheme.surfaceContainerHigh),
        scheme.onSurface,
        scheme.success,
        Color.lerp(scheme.success, scheme.surface, 0.8)!,
        M3EIcons.cloud_done,
      ),
      (true, false, _) => (
        scheme.surfaceContainerHigh,
        scheme.onSurface,
        scheme.outline,
        scheme.surface,
        M3EIcons.cloud_off,
      ),
      _ => (
        scheme.primaryContainer,
        scheme.onPrimaryContainer,
        scheme.primary,
        scheme.onPrimary,
        M3EIcons.smartphone,
      ),
    };

    return ClipRRect(
      borderRadius: .circular(AppRadius.xl + 8),
      child: Stack(
        children: [
          Container(
            width: double.infinity,
            color: surface,
            padding: const .all(AppSpacing.xl),
            child: Column(
              crossAxisAlignment: .start,
              spacing: AppSpacing.xl,
              children: [
                Column(
                  crossAxisAlignment: .start,
                  spacing: AppSpacing.xs,
                  children: [
                    FittedBox(
                      fit: .scaleDown,
                      alignment: .centerLeft,
                      child: Text(
                        isOnline ? (user?.email ?? 'Account') : 'Local Library',
                        style: typeScale.headlineSmall.copyWith(
                          fontWeight: .w700,
                          color: onSurface,
                        ),
                        maxLines: 1,
                      ),
                    ).paddingOnly(right: 88),
                    if (_statusTitle(isOnline) case final title?)
                      Text(
                        title,
                        style: typeScale.titleMedium.copyWith(fontWeight: .w600, color: onSurface),
                      ),
                    Text(
                      _statusSubtitle(isOnline),
                      style: typeScale.bodyMedium.copyWith(color: onSurface),
                    ),
                    InkWell(
                      onTap: controller.onOpenWordCloud,
                      borderRadius: .circular(AppRadius.sm),
                      child: Row(
                        mainAxisSize: .min,
                        spacing: AppSpacing.xs,
                        children: [
                          Text(
                            controller.ficCount.hasData
                                ? '${controller.ficCount.data} fics'
                                : '... fics',
                            style: typeScale.bodyMedium.copyWith(
                              fontWeight: .w600,
                              color: onSurface,
                            ),
                          ),
                          Icon(M3EIcons.chevron_right, size: 18, color: onSurface),
                        ],
                      ),
                    ),
                  ],
                ),
                Wrap(
                  spacing: AppSpacing.sm,
                  crossAxisAlignment: .center,
                  children: [
                    if (isOnline)
                      M3EButton.icon(
                        size: M3EButtonSize.xs,
                        onPressed: controller.isConnected && !controller.isSyncing
                            ? controller.onSyncNow
                            : null,
                        icon: const Icon(M3EIcons.sync),
                        label: Text(controller.isSyncing ? 'Syncing...' : 'Sync now'),
                        decoration: M3EButtonDecoration(
                          backgroundColor: WidgetStateProperty.all(seal),
                          foregroundColor: WidgetStateProperty.all(onSeal),
                        ),
                      ),
                    if (isOnline)
                      M3EButton.icon(
                        size: M3EButtonSize.xs,
                        style: M3EButtonStyle.tonal,
                        onPressed: controller.isConnected ? controller.onChangePassword : null,
                        icon: const Icon(M3EIcons.lock_reset),
                        label: const Text('Password'),
                        decoration: M3EButtonDecoration(
                          backgroundColor: WidgetStateProperty.all(onSurface.alphaPercent(12)),
                          foregroundColor: WidgetStateProperty.all(onSurface),
                        ),
                      ),
                    M3EButton.icon(
                      size: M3EButtonSize.xs,
                      style: M3EButtonStyle.tonal,
                      onPressed: controller.onLogout,
                      icon: const Icon(M3EIcons.logout),
                      label: Text(user?.isOffline == true ? 'Exit Guest' : 'Sign Out'),
                      decoration: M3EButtonDecoration(
                        backgroundColor: WidgetStateProperty.all(onSurface.alphaPercent(12)),
                        foregroundColor: WidgetStateProperty.all(onSurface),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Positioned(
            top: -24,
            right: -24,
            child: M3EShapeContainer(
              kind: M3EShapeKind.cookie12Sided,
              width: 120,
              height: 120,
              color: seal,
              child: Padding(
                padding: const .only(top: 18, right: 16),
                child: Center(child: Icon(sealIcon, size: 36, color: onSeal)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String? _statusTitle(bool isOnline) {
    if (!isOnline) return 'Offline mode';
    if (!controller.isConnected) return 'Offline';
    if (controller.syncError != null) return 'Sync error';
    if (controller.isSyncing) return 'Syncing...';
    return null;
  }

  String _statusSubtitle(bool isOnline) {
    if (!isOnline) return 'Stored locally on this device.';
    if (controller.syncError != null) return controller.syncError!;
    if (!controller.isConnected) return 'Connect to sync';
    final lastSyncAt = controller.lastSyncAt;
    if (lastSyncAt != null) {
      return 'Last synced ${DateFormat.yMMMd().add_jm().format(lastSyncAt.toLocal())}';
    }
    return 'Never synced';
  }
}
