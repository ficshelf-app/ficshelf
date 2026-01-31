import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

class AppNotifications {
  static void showSuccess(BuildContext context, String message, {SnackBarAction? action}) {
    _show(
      context,
      message: message,
      icon: Icons.check_circle_outline,
      color: context.primary,
      backgroundColor: context.primaryContainer.withValues(alpha: 0.9),
      action: action,
    );
  }

  static void showError(BuildContext context, String message, {SnackBarAction? action}) {
    _show(
      context,
      message: message,
      icon: Icons.error_outline,
      color: context.error,
      backgroundColor: context.errorContainer.withValues(alpha: 0.9),
      action: action,
    );
  }

  static void showInfo(BuildContext context, String message, {SnackBarAction? action}) {
    _show(
      context,
      message: message,
      icon: Icons.info_outline,
      color: context.secondary,
      backgroundColor: context.secondaryContainer.withValues(alpha: 0.9),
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
            Expanded(
              child: Text(
                message,
                style: context.bodyMedium?.copyWith(
                  color: color.withValues(alpha: 0.9),
                  fontWeight: .w500,
                ),
              ),
            ),
          ],
        ),
        backgroundColor: backgroundColor,
        behavior: .floating,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: .circular(16),
          side: BorderSide(color: color.withValues(alpha: 0.2)),
        ),
        margin: .fromLTRB(16, 0, 16, MediaQuery.of(context).padding.bottom - 72),
        duration: const Duration(seconds: 4),
        action: action,
      ),
    );
  }
}
