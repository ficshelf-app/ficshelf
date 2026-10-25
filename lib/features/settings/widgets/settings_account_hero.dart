import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/widgets/sealed_header.dart';
import 'package:ficshelf/features/settings/use_settings_controller.dart';
import 'package:intl/intl.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class SettingsAccountHero extends StatelessWidget {
  const new({required this.controller, super.key});
  final SettingsControllerState controller;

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
        isOnline ? M3EIcons.cloud_done : M3EIcons.smartphone,
      ),
    };

    return SealedHeader(
      color: surface,
      seal: M3EShapeContainer(
        kind: M3EShapeKind.cookie12Sided,
        width: 120,
        height: 120,
        color: seal,
        child: Padding(
          padding: const .only(top: AppSpacing.md, right: AppSpacing.lg),
          child: Center(
            child: Icon(sealIcon, size: AppIconSize.xl, color: onSeal),
          ),
        ),
      ),
      padding: const .fromLTRB(AppSpacing.xl, AppSpacing.xl, AppSpacing.xl, AppSpacing.md),
      child: Column(
        crossAxisAlignment: .start,
        spacing: AppSpacing.lg,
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
                  style: typeScale.headlineSmall.copyWith(fontWeight: .w700, color: onSurface),
                  maxLines: 1,
                ),
              ).paddingOnly(right: SealedHeader.sealTextClearance),
              Text(_statusText(isOnline), style: typeScale.bodyMedium.copyWith(color: onSurface)),
              InkWell(
                onTap: controller.onOpenWordCloud,
                borderRadius: .circular(AppRadius.sm),
                child: Row(
                  mainAxisSize: .min,
                  spacing: AppSpacing.xs,
                  children: [
                    Text(
                      controller.ficCount.hasData ? '${controller.ficCount.data} fics' : '... fics',
                      style: typeScale.bodyMedium.copyWith(color: onSurface),
                    ),
                    Icon(M3EIcons.chevron_right, size: AppIconSize.md, color: onSurface),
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
                  icon: controller.isSyncing
                      ? M3ELoadingIndicator(size: 24, color: onSeal)
                      : const Icon(M3EIcons.sync),
                  label: const Text('Sync now'),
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
    );
  }

  String _statusText(bool isOnline) {
    if (!isOnline) return 'Offline mode · Stored locally on this device';
    if (controller.syncError != null) return controller.syncError!;
    if (!controller.isConnected) return 'Offline · Connect to sync';
    if (controller.isSyncing) return 'Syncing...';
    final lastSyncAt = controller.lastSyncAt;
    if (lastSyncAt != null) {
      return 'Last synced ${DateFormat.yMMMd().add_jm().format(lastSyncAt.toLocal())}';
    }
    return 'Never synced';
  }
}
