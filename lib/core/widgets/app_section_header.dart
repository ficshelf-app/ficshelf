import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:material_3_expressive/components/buttons/enums/m3e_button_enums.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class AppSectionHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? action;
  final VoidCallback? onActionPressed;
  final String? actionLabel;

  const AppSectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.action,
    this.onActionPressed,
    this.actionLabel,
  });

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
              style: typeScale.titleMedium.copyWith(fontWeight: .bold, color: scheme.onSurface),
            ),
            if (subtitle != null)
              Text(subtitle!, style: typeScale.bodySmall.copyWith(color: scheme.onSurfaceVariant)),
          ],
        ).expanded(),
        Row(
          spacing: AppSpacing.sm,
          children: [
            ?action,
            if (onActionPressed != null)
              M3EButton(
                style: M3EButtonStyle.text,
                size: M3EButtonSize.xs,
                onPressed: onActionPressed,
                child: Text(actionLabel ?? 'View All'),
              ),
          ],
        ),
      ],
    ).paddingLTRB(AppSpacing.lg, AppSpacing.sm, AppSpacing.sm, AppSpacing.sm);
  }
}
