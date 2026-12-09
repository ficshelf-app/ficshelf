import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/utils/destructive_style.dart';
import 'package:ficshelf/core/widgets/app_section.dart';
import 'package:ficshelf/core/widgets/app_section_header.dart';
import 'package:ficshelf/features/settings/use_danger_zone_controller.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class SettingsDangerZoneSection extends HookWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = useDangerZoneController();
    final theme = M3ETheme.of(context);
    final scheme = theme.colorScheme;
    final typeScale = theme.typeScale;
    final user = controller.user;
    final isOnline = user?.isOnline == true;

    return AppSection(
      header: const AppSectionHeader(title: 'Danger zone'),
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
                Icon(M3EIcons.warning_amber_rounded, color: scheme.error, size: AppIconSize.md),
                Text(
                  'These actions are permanent.',
                  style: typeScale.bodySmall.copyWith(
                    color: scheme.error,
                    fontWeight: AppWeight.medium,
                  ),
                ).expanded(),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            _DangerRow(
              title: 'Delete library',
              subtitle: 'Removes every fic and milestone. Shelves and settings stay.',
              buttonLabel: 'Delete library',
              onPressed: controller.onDeleteAllData,
            ),
            if (isOnline || user?.isOffline == true) ...[
              const SizedBox(height: AppSpacing.md),
              M3EDivider(color: scheme.outlineVariant.alphaPercent(40)),
              const SizedBox(height: AppSpacing.md),
              _DangerRow(
                title: isOnline ? 'Delete account' : 'Reset local data',
                subtitle: isOnline
                    ? (controller.isConnected
                          ? 'Delete account and synced fics'
                          : 'Go online to delete your account')
                    : 'Removes all fics and shelves, then leaves guest mode.',
                buttonLabel: isOnline ? 'Delete account' : 'Reset',
                onPressed: (isOnline && !controller.isConnected)
                    ? null
                    : controller.onDeleteAccount,
              ),
            ],
          ],
        ),
      ).paddingSymmetric(horizontal: AppSpacing.sm),
    );
  }
}

class _DangerRow extends StatelessWidget {
  const new({
    required this.title,
    required this.subtitle,
    required this.buttonLabel,
    required this.onPressed,
  });
  final String title;
  final String subtitle;
  final String buttonLabel;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = M3ETheme.of(context);
    final scheme = theme.colorScheme;
    final typeScale = theme.typeScale;

    return Row(
      mainAxisAlignment: .spaceBetween,
      children: [
        Column(
          crossAxisAlignment: .start,
          children: [
            Text(
              title,
              style: theme.typography.emphasized.titleSmall.copyWith(color: scheme.onSurface),
            ),
            const SizedBox(height: AppSpacing.xxs),
            Text(subtitle, style: typeScale.bodySmall.copyWith(color: scheme.onSurfaceVariant)),
          ],
        ).expanded(),
        const SizedBox(width: AppSpacing.sm),
        M3EButton(
          style: M3EButtonStyle.tonal,
          size: M3EButtonSize.xs,
          decoration: destructiveTonal(scheme),
          onPressed: onPressed,
          child: Text(buttonLabel),
        ),
      ],
    );
  }
}
