import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/utils/scheme_colors.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

enum DashboardBannerTone { info, warning }

class DashboardBannerItem {
  const new({
    required this.id,
    required this.title,
    required this.description,
    required this.icon,
    required this.onDismiss,
    this.shape = M3EShapeKind.sunny,
    this.tone = DashboardBannerTone.info,
    this.onTap,
  });

  final String id;
  final String title;
  final String description;
  final IconData icon;
  final M3EShapeKind shape;
  final DashboardBannerTone tone;
  final VoidCallback? onTap;
  final VoidCallback onDismiss;
}

class DashboardBannerCard extends StatelessWidget {
  const new({required this.banner, required this.onDismiss, super.key});

  final DashboardBannerItem banner;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final theme = M3ETheme.of(context);
    final scheme = theme.colorScheme;
    final typeScale = theme.typeScale;

    final (surface, sealColor, onSealColor, bodyColor) = switch (banner.tone) {
      DashboardBannerTone.warning => (
        scheme.warningSurface,
        scheme.warning,
        scheme.onWarningSeal,
        scheme.onSurface,
      ),
      DashboardBannerTone.info => (
        scheme.surfaceContainerHigh,
        scheme.primary,
        scheme.onPrimary,
        scheme.onSurfaceVariant,
      ),
    };

    return Padding(
      padding: const .symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xs),
      child: M3ECard(
        variant: M3ECardVariant.filled,
        color: surface,
        padding: EdgeInsets.zero,
        onPressed: banner.onTap,
        child: Row(
          spacing: AppSpacing.md,
          children: [
            M3EShapeContainer(
              kind: banner.shape,
              width: 52,
              height: 52,
              color: sealColor,
              child: Center(
                child: Icon(banner.icon, color: onSealColor, size: AppIconSize.lg),
              ),
            ),
            Column(
              crossAxisAlignment: .start,
              mainAxisSize: .min,
              children: [
                Text(
                  banner.title,
                  style: theme.typography.emphasized.titleMedium.copyWith(color: scheme.onSurface),
                ),
                Text(banner.description, style: typeScale.bodySmall.copyWith(color: bodyColor)),
              ],
            ).expanded(),
            M3EIconButton(
              icon: Icon(M3EIcons.close, size: AppIconSize.md, color: scheme.onSurface),
              onPressed: onDismiss,
              tooltip: 'Dismiss',
              variant: .standard,
            ),
          ],
        ).paddingSymmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.md),
      ),
    );
  }
}
