import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/utils/scheme_colors.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class NoticeBanner extends StatelessWidget {
  const new({
    required this.icon,
    required this.title,
    required this.body,
    required this.onDismiss,
    this.onTap,
    super.key,
  });
  final IconData icon;
  final String title;
  final String body;
  final VoidCallback onDismiss;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = M3ETheme.of(context).colorScheme;
    final typeScale = M3ETheme.of(context).typeScale;
    final surface = scheme.warningSurface;
    final onSeal = scheme.onWarningSeal;

    return Padding(
      padding: const .symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xs),
      child: M3ECard(
        variant: M3ECardVariant.filled,
        color: surface,
        padding: EdgeInsets.zero,
        onPressed: onTap,
        child: Row(
          spacing: AppSpacing.md,
          children: [
            M3EShapeContainer(
              kind: M3EShapeKind.sunny,
              width: 52,
              height: 52,
              color: scheme.warning,
              child: Center(
                child: Icon(icon, color: onSeal, size: AppIconSize.lg),
              ),
            ),
            Column(
              crossAxisAlignment: .start,
              mainAxisSize: .min,
              children: [
                Text(
                  title,
                  style: typeScale.titleMedium.copyWith(fontWeight: .w700, color: scheme.onSurface),
                ),
                Text(body, style: typeScale.bodySmall.copyWith(color: scheme.onSurface)),
              ],
            ).expanded(),
            M3EIconButton(
              icon: Icon(M3EIcons.close, size: AppIconSize.md, color: scheme.onSurface),
              onPressed: onDismiss,
              variant: .standard,
            ),
          ],
        ).paddingSymmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.md),
      ),
    );
  }
}
