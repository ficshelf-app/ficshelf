import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:flutter/material.dart';

class DashboardSectionHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? action;
  final VoidCallback? onActionPressed;
  final String? actionLabel;

  const DashboardSectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.action,
    this.onActionPressed,
    this.actionLabel,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: .spaceBetween,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: .start,
            children: [
              Text(
                title,
                style: context.titleMedium?.copyWith(fontWeight: .bold, color: context.onSurface),
              ),
              if (subtitle != null)
                Text(
                  subtitle!,
                  style: context.bodySmall?.copyWith(color: context.onSurfaceVariant),
                ),
            ],
          ),
        ),
        Row(
          spacing: 8,
          children: [
            if (action != null) action!,
            if (onActionPressed != null)
              TextButton(
                style: TextButton.styleFrom(
                  visualDensity: .compact,
                  foregroundColor: context.primary,
                  tapTargetSize: .shrinkWrap,
                  textStyle: context.bodySmall,
                ),
                onPressed: onActionPressed,
                child: Text(actionLabel ?? "View All"),
              ),
          ],
        ),
      ],
    ).paddingLTRB(16, 16, 8, 8);
  }
}
