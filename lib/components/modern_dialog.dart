import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

class ModernDialog extends StatelessWidget {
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
  final bool isDestructive;
  final double maxWidth;

  const ModernDialog({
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
    this.isDestructive = false,
    this.maxWidth = 400,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveIconColor = iconColor ?? (isDestructive ? context.error : context.primary);
    final effectiveIconContainerColor =
        iconContainerColor ??
        (isDestructive
            ? context.errorContainer.withValues(alpha: 0.5)
            : context.primaryContainer.withValues(alpha: 0.5));

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const .symmetric(horizontal: 16),
      child: Container(
        constraints: BoxConstraints(maxWidth: maxWidth),
        decoration: BoxDecoration(
          color: context.surface,
          borderRadius: .circular(28),
          border: Border.all(
            color: effectiveIconColor.withValues(alpha: isDestructive ? 0.2 : 0.1),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDestructive ? 0.2 : 0.15),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        padding: const .all(24),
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
              style: context.headlineSmall?.copyWith(fontWeight: .bold, color: context.onSurface),
              textAlign: .center,
            ),
            if (body != null) ...[
              const SizedBox(height: 12),
              Text(
                body!,
                textAlign: .center,
                style: context.bodyLarge?.copyWith(color: context.onSurfaceVariant, height: 1.5),
              ),
            ],
            if (content != null) ...[const SizedBox(height: 24), content!],
            const SizedBox(height: 32),
            Container(
              width: .infinity,
              decoration: BoxDecoration(
                borderRadius: .circular(12),
                boxShadow: [
                  BoxShadow(
                    color: (isDestructive ? context.error : context.primary).withValues(alpha: 0.3),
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
                        padding: const .symmetric(vertical: 16),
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
                        padding: const .symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: .circular(12)),
                        elevation: 0,
                      ),
                      child: Text(primaryActionLabel),
                    ),
            ),
            const SizedBox(height: 12),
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
