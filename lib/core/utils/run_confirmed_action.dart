import 'package:ficshelf/core/widgets/custom_dialog.dart';
import 'package:ficshelf/core/utils/app_notifications.dart';
import 'package:ficshelf/core/utils/error_reporter.dart';
import 'package:material_ui/material_ui.dart';

Future<bool> runConfirmedAction(
  BuildContext context, {
  required IconData icon,
  required String title,
  required String body,
  required String confirmLabel,
  IconData? confirmIcon,
  bool isDestructive = false,
  bool barrierDismissible = true,
  required Future<void> Function() action,
  String? successMessage,
  String? errorMessage,
  ErrorReporter? errorReporter,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    barrierDismissible: barrierDismissible,
    builder: (dialogContext) => CustomDialog(
      icon: icon,
      title: title,
      body: body,
      primaryActionLabel: confirmLabel,
      primaryActionIcon: confirmIcon,
      onPrimaryAction: () => Navigator.of(dialogContext).pop(true),
      onSecondaryAction: () => Navigator.of(dialogContext).pop(false),
      isDestructive: isDestructive,
    ),
  );

  if (confirmed != true || !context.mounted) {
    return false;
  }

  try {
    await action();
    if (successMessage != null && context.mounted) {
      AppNotifications.showSuccess(context, successMessage);
    }
    return true;
  } catch (e, stackTrace) {
    if (!context.mounted) {
      return false;
    }

    if (errorReporter != null) {
      errorReporter.handle(e, stackTrace, context: context, message: errorMessage ?? e.toString());
    } else {
      AppNotifications.showError(context, errorMessage ?? e.toString());
    }
    return false;
  }
}
