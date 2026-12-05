import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class AppNotifications {
  static final messengerKey = GlobalKey<ScaffoldMessengerState>();

  static void show(BuildContext context, String message) {
    _show(context, ScaffoldMessenger.maybeOf(context), message: message);
  }

  static void showError(BuildContext context, String message) {
    _show(
      context,
      ScaffoldMessenger.maybeOf(context),
      message: message,
      tone: .error,
      icon: M3EIcons.error_outline_rounded,
    );
  }

  /// For results that outlive the screen that started them. Needs [messengerKey] on the app.
  static void showGlobal(String message) {
    if (messengerKey.currentState case final messenger?) {
      _show(messenger.context, messenger, message: message);
    }
  }

  static void _show(
    BuildContext context,
    ScaffoldMessengerState? messenger, {
    required String message,
    M3ESnackbarTone tone = .accent,
    IconData? icon,
  }) {
    if (messenger == null) return;
    final snackTheme = M3ETheme.of(context).snackBarTheme;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: .floating,
          dismissDirection: .horizontal,
          backgroundColor: Colors.transparent,
          elevation: 0,
          clipBehavior: .none,
          padding: .zero,
          margin: EdgeInsets.fromLTRB(
            snackTheme.overlayHorizontalInset,
            0,
            snackTheme.overlayHorizontalInset,
            AppSpacing.xs,
          ),
          duration: snackTheme.defaultDuration,
          content: M3ESnackbarDismissScope(
            dismiss: messenger.hideCurrentSnackBar,
            child: Center(
              child: M3ESnackbar(message: message, tone: tone, icon: icon),
            ),
          ),
        ),
      );
  }
}
