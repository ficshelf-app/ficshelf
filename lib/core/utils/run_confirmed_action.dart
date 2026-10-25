import 'package:ficshelf/core/utils/app_notifications.dart';
import 'package:ficshelf/core/utils/error_reporter.dart';
import 'package:ficshelf/core/widgets/m3e_surfaces.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

Future<bool> runConfirmedAction(
  BuildContext context, {
  required IconData icon,
  required String title,
  required String body,
  required String confirmLabel,
  required Future<void> Function() action,
  IconData? confirmIcon,
  bool isDestructive = false,
  bool barrierDismissible = true,
  String? successMessage,
  String? errorMessage,
  ErrorReporter? errorReporter,
}) async {
  final confirmed = await M3EDialog.show<bool>(
    context,
    barrierDismissible: barrierDismissible,
    dialog: Builder(
      builder: (dialogContext) {
        final scheme = M3ETheme.of(dialogContext).colorScheme;
        final typeScale = M3ETheme.of(dialogContext).typeScale;
        return M3ESurface(
          child: M3EDialog(
            icon: Icon(icon),
            title: title,
            content: Text(body, style: typeScale.bodyMedium),
            actions: [
              M3EButton.text(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: const Text('Cancel'),
              ),
              M3EButton.icon(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                icon: Icon(confirmIcon ?? icon),
                label: Text(confirmLabel),
                decoration: isDestructive
                    ? M3EButtonDecoration(
                        backgroundColor: WidgetStateProperty.all(scheme.error),
                        foregroundColor: WidgetStateProperty.all(scheme.onError),
                      )
                    : null,
              ),
            ],
          ),
        );
      },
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

Future<bool> confirmDiscard(BuildContext context, {String? body}) => runConfirmedAction(
  context,
  icon: M3EIcons.edit_off_rounded,
  title: 'Discard changes?',
  body: body ?? "Your changes haven't been saved.",
  confirmLabel: 'Discard',
  confirmIcon: M3EIcons.delete_sweep_outlined,
  isDestructive: true,
  action: () async {},
);
