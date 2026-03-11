import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:ficshelf/utils/design_tokens.dart';

class AppNotifications {
  static void showSuccess(BuildContext context, String message, {SnackBarAction? action}) {
    _show(
      context,
      message: message,
      icon: Icons.check_circle_outline,
      color: context.primary,
      backgroundColor: context.primaryContainer.alphaPercent(90),
      action: action,
    );
  }

  static void showError(BuildContext context, String message, {SnackBarAction? action}) {
    _show(
      context,
      message: message,
      icon: Icons.error_outline,
      color: context.error,
      backgroundColor: context.errorContainer.alphaPercent(90),
      action: action,
    );
  }

  static void showInfo(BuildContext context, String message, {SnackBarAction? action}) {
    _show(
      context,
      message: message,
      icon: Icons.info_outline,
      color: context.secondary,
      backgroundColor: context.secondaryContainer.alphaPercent(90),
      action: action,
    );
  }

  static void _show(
    BuildContext context, {
    required String message,
    required IconData icon,
    required Color color,
    required Color backgroundColor,
    SnackBarAction? action,
  }) {
    final resolvedAction = action == null
        ? null
        : SnackBarAction(
            label: action.label,
            onPressed: action.onPressed,
            textColor: color,
            disabledTextColor: color.alphaPercent(45),
          );
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              icon,
              color: color,
              size: 24,
            ).animate().scale(duration: 400.ms, curve: Curves.easeOutBack).fadeIn(),
            const SizedBox(width: 12),
            Text(
              message,
              style: context.bodyMedium?.copyWith(color: color.alphaPercent(90), fontWeight: .w500),
              maxLines: 2,
              overflow: .ellipsis,
            ).expanded(),
          ],
        ),
        backgroundColor: backgroundColor,
        behavior: .floating,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: .circular(16),
          side: BorderSide(color: color.alphaPercent(20)),
        ),
        margin: const .only(left: AppSpacing.lg, right: AppSpacing.lg, bottom: AppSpacing.sm),
        duration: const Duration(seconds: 4),
        action: resolvedAction,
      ),
    );
  }
}
