import 'package:ficshelf/core/widgets/m3e_snackbars_ex/app_snackbar.dart';
import 'package:material_ui/material_ui.dart';

export 'package:ficshelf/core/widgets/m3e_snackbars_ex/app_snackbar.dart'
    show AppNotificationAction;

class AppNotifications {
  static void showSuccess(
    BuildContext context,
    String message, {
    AppNotificationAction? primaryAction,
    AppNotificationAction? secondaryAction,
    AppNotificationAction? tertiaryAction,
    bool persist = false,
  }) {
    _show(
      context,
      message: message,
      kind: AppSnackbarKind.success,
      primaryAction: primaryAction,
      secondaryAction: secondaryAction,
      tertiaryAction: tertiaryAction,
      persist: persist,
    );
  }

  static void showError(
    BuildContext context,
    String message, {
    AppNotificationAction? primaryAction,
    AppNotificationAction? secondaryAction,
    AppNotificationAction? tertiaryAction,
    bool persist = false,
  }) {
    _show(
      context,
      message: message,
      kind: AppSnackbarKind.error,
      primaryAction: primaryAction,
      secondaryAction: secondaryAction,
      tertiaryAction: tertiaryAction,
      persist: persist,
    );
  }

  static void showInfo(
    BuildContext context,
    String message, {
    AppNotificationAction? primaryAction,
    AppNotificationAction? secondaryAction,
    AppNotificationAction? tertiaryAction,
    bool persist = false,
  }) {
    _show(
      context,
      message: message,
      kind: AppSnackbarKind.info,
      primaryAction: primaryAction,
      secondaryAction: secondaryAction,
      tertiaryAction: tertiaryAction,
      persist: persist,
    );
  }

  static void _show(
    BuildContext context, {
    required String message,
    required AppSnackbarKind kind,
    AppNotificationAction? primaryAction,
    AppNotificationAction? secondaryAction,
    AppNotificationAction? tertiaryAction,
    bool persist = false,
  }) {
    final actions = <AppNotificationAction>[?primaryAction, ?secondaryAction, ?tertiaryAction];

    AppSnackbar.show(context, message: message, kind: kind, actions: actions, persist: persist);
  }
}
