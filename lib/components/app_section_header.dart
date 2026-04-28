import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/utils/design_tokens.dart';
import 'package:flutter/material.dart';
import 'package:widgetbook_annotation/widgetbook_annotation.dart' as widgetbook;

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
    return Row(
      mainAxisAlignment: .spaceBetween,
      children: [
        Column(
          crossAxisAlignment: .start,
          children: [
            Text(
              title,
              style: context.titleMedium?.copyWith(fontWeight: .bold, color: context.onSurface),
            ),
            if (subtitle != null)
              Text(subtitle!, style: context.bodySmall?.copyWith(color: context.onSurfaceVariant)),
          ],
        ).expanded(),
        Row(
          spacing: AppSpacing.sm,
          children: [
            ?action,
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
    ).paddingLTRB(AppSpacing.lg, AppSpacing.sm, AppSpacing.sm, AppSpacing.sm);
  }
}

@widgetbook.UseCase(name: 'Default', type: AppSectionHeader)
Widget buildAppSectionHeaderUseCase(BuildContext context) {
  return const AppSectionHeader(
    title: 'Recently Added',
    subtitle: 'Your latest discoveries',
  );
}

@widgetbook.UseCase(name: 'With Action', type: AppSectionHeader)
Widget buildAppSectionHeaderWithActionUseCase(BuildContext context) {
  return AppSectionHeader(
    title: 'Library',
    subtitle: 'All your stories',
    actionLabel: 'View All',
    onActionPressed: () {},
  );
}

