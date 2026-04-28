import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:widgetbook_annotation/widgetbook_annotation.dart' as widgetbook;

class CustomDialog extends StatelessWidget {
  final IconData icon;
  final Color? iconColor;
  final Color? iconContainerColor;
  final String title;
  final String? body;
  final Widget? content;
  final String primaryActionLabel;
  final VoidCallback onPrimaryAction;
  final IconData? primaryActionIcon;
  final String secondaryActionLabel;
  final VoidCallback onSecondaryAction;
  final String? tertiaryActionLabel;
  final VoidCallback? onTertiaryAction;
  final IconData? tertiaryActionIcon;
  final bool isTertiaryDestructive;
  final IconData? primaryActionSecondaryIcon;
  final String? primaryActionSecondaryTooltip;
  final VoidCallback? onPrimaryActionSecondary;
  final bool isPrimaryActionSecondaryDestructive;
  final bool isDestructive;
  final double maxWidth;

  const CustomDialog({
    super.key,
    required this.icon,
    this.iconColor,
    this.iconContainerColor,
    required this.title,
    this.body,
    this.content,
    required this.primaryActionLabel,
    required this.onPrimaryAction,
    this.primaryActionIcon,
    this.secondaryActionLabel = 'Cancel',
    required this.onSecondaryAction,
    this.tertiaryActionLabel,
    this.onTertiaryAction,
    this.tertiaryActionIcon,
    this.isTertiaryDestructive = false,
    this.primaryActionSecondaryIcon,
    this.primaryActionSecondaryTooltip,
    this.onPrimaryActionSecondary,
    this.isPrimaryActionSecondaryDestructive = false,
    this.isDestructive = false,
    this.maxWidth = 400,
  });

  @override
  Widget build(BuildContext context) {
    const actionHeight = 48.0;
    final effectiveIconColor = iconColor ?? (isDestructive ? context.error : context.primary);
    final effectiveIconContainerColor =
        iconContainerColor ??
        (isDestructive
            ? context.errorContainer.alphaPercent(50)
            : context.primaryContainer.alphaPercent(50));

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const .symmetric(horizontal: 16),
      child: Container(
        padding: const .all(24),
        constraints: BoxConstraints(
          maxWidth: maxWidth,
          maxHeight: MediaQuery.of(context).size.height * 0.9,
        ),
        decoration: BoxDecoration(
          color: context.surface,
          borderRadius: .circular(28),
          border: Border.all(color: effectiveIconColor.alphaPercent(isDestructive ? 20 : 10)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.alphaPercent(isDestructive ? 20 : 15),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: .min,
          children: [
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: .min,
                  children: [
                    Container(
                      padding: const .all(16),
                      decoration: BoxDecoration(color: effectiveIconContainerColor, shape: .circle),
                      child: Icon(icon, size: 32, color: effectiveIconColor),
                    ).animate().scale(duration: 400.ms, curve: Curves.easeOutBack).fadeIn(),
                    const SizedBox(height: 24),
                    Text(
                      title,
                      style: context.headlineSmall?.copyWith(
                        fontWeight: .bold,
                        color: context.onSurface,
                      ),
                      textAlign: .center,
                    ),
                    if (body != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        body!,
                        textAlign: .center,
                        style: context.bodyLarge?.copyWith(
                          color: context.onSurfaceVariant,
                          height: 1.5,
                        ),
                      ),
                    ],
                    if (content != null) ...[const SizedBox(height: 24), content!],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 32),
            Row(
              children: [
                Container(
                  decoration: BoxDecoration(
                    borderRadius: .circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: (isDestructive ? context.error : context.primary).alphaPercent(30),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: primaryActionIcon != null
                      ? FilledButton.icon(
                          onPressed: onPrimaryAction,
                          style: FilledButton.styleFrom(
                            backgroundColor: isDestructive ? context.error : context.primary,
                            foregroundColor: isDestructive ? context.onError : context.onPrimary,
                            minimumSize: const Size(0, actionHeight),
                            padding: const .symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(borderRadius: .circular(12)),
                            elevation: 0,
                          ),
                          icon: Icon(primaryActionIcon),
                          label: Text(primaryActionLabel),
                        )
                      : FilledButton(
                          onPressed: onPrimaryAction,
                          style: FilledButton.styleFrom(
                            backgroundColor: isDestructive ? context.error : context.primary,
                            foregroundColor: isDestructive ? context.onError : context.onPrimary,
                            minimumSize: const Size(0, actionHeight),
                            padding: const .symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(borderRadius: .circular(12)),
                            elevation: 0,
                          ),
                          child: Text(primaryActionLabel),
                        ),
                ).expanded(),
                if (primaryActionSecondaryIcon != null && onPrimaryActionSecondary != null) ...[
                  const SizedBox(width: 12),
                  SizedBox(
                    width: actionHeight,
                    height: actionHeight,
                    child: primaryActionSecondaryTooltip != null
                        ? Tooltip(
                            message: primaryActionSecondaryTooltip!,
                            child: FilledButton(
                              onPressed: onPrimaryActionSecondary,
                              style: FilledButton.styleFrom(
                                backgroundColor: isPrimaryActionSecondaryDestructive
                                    ? context.error
                                    : context.primaryContainer,
                                foregroundColor: isPrimaryActionSecondaryDestructive
                                    ? context.onError
                                    : context.onPrimaryContainer,
                                padding: const .symmetric(vertical: 12),
                                shape: RoundedRectangleBorder(borderRadius: .circular(12)),
                                elevation: 0,
                              ),
                              child: Icon(primaryActionSecondaryIcon),
                            ),
                          )
                        : FilledButton(
                            onPressed: onPrimaryActionSecondary,
                            style: FilledButton.styleFrom(
                              backgroundColor: isPrimaryActionSecondaryDestructive
                                  ? context.error
                                  : context.primaryContainer,
                              foregroundColor: isPrimaryActionSecondaryDestructive
                                  ? context.onError
                                  : context.onPrimaryContainer,
                              padding: const .symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(borderRadius: .circular(12)),
                              elevation: 0,
                            ),
                            child: Icon(primaryActionSecondaryIcon),
                          ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 12),
            if (tertiaryActionLabel != null && onTertiaryAction != null) ...[
              SizedBox(
                width: .infinity,
                child: tertiaryActionIcon != null
                    ? TextButton.icon(
                        onPressed: onTertiaryAction,
                        style: TextButton.styleFrom(
                          foregroundColor: isTertiaryDestructive
                              ? context.error
                              : context.onSurface,
                          padding: const .symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(borderRadius: .circular(12)),
                        ),
                        icon: Icon(tertiaryActionIcon),
                        label: Text(tertiaryActionLabel!),
                      )
                    : TextButton(
                        onPressed: onTertiaryAction,
                        style: TextButton.styleFrom(
                          foregroundColor: isTertiaryDestructive
                              ? context.error
                              : context.onSurface,
                          padding: const .symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(borderRadius: .circular(12)),
                        ),
                        child: Text(tertiaryActionLabel!),
                      ),
              ),
              const SizedBox(height: 8),
            ],
            SizedBox(
              width: .infinity,
              child: TextButton(
                onPressed: onSecondaryAction,
                style: TextButton.styleFrom(
                  foregroundColor: context.onSurface,
                  padding: const .symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: .circular(12)),
                ),
                child: Text(secondaryActionLabel),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

@widgetbook.UseCase(name: 'Default', type: CustomDialog)
Widget buildCustomDialogUseCase(BuildContext context) {
  return CustomDialog(
    icon: Icons.warning_rounded,
    title: 'Are you sure?',
    body: 'This action cannot be undone and will permanently delete this item.',
    primaryActionLabel: 'Delete',
    onPrimaryAction: () {},
    secondaryActionLabel: 'Cancel',
    onSecondaryAction: () {},
    isDestructive: true,
  );
}

