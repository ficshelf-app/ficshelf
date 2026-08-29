import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class AppNotificationAction {
  final String label;
  final VoidCallback onPressed;

  const AppNotificationAction({required this.label, required this.onPressed});
}

/// Thin facade over the stock M3E snackbar. Tones/icons were dropped with
/// the custom snackbar fork — the M3E bar is a plain message + one action.
class AppNotifications {
  static void showSuccess(BuildContext context, String message, {AppNotificationAction? action}) {
    _show(context, message: message, action: action);
  }

  static void showError(BuildContext context, String message, {AppNotificationAction? action}) {
    _show(context, message: message, action: action);
  }

  static void showInfo(BuildContext context, String message, {AppNotificationAction? action}) {
    _show(context, message: message, action: action);
  }

  static void _show(
    BuildContext context, {
    required String message,
    AppNotificationAction? action,
  }) {
    M3ESnackbar.show(
      context,
      message: message,
      actionLabel: action?.label,
      onAction: action?.onPressed,
    );
  }
}
