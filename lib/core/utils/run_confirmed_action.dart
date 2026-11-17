import 'package:ficshelf/core/utils/app_notifications.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/utils/destructive_style.dart';
import 'package:ficshelf/core/utils/error_reporter.dart';
import 'package:ficshelf/core/utils/user_message.dart';
import 'package:ficshelf/core/widgets/m3e_surfaces.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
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
  String? confirmPhrase,
  String? successMessage,
  String? errorMessage,
  ErrorReporter? errorReporter,
}) async {
  final confirmed = await M3EDialog.show<bool>(
    context,
    barrierDismissible: barrierDismissible,
    dialog: HookBuilder(
      builder: (dialogContext) {
        final scheme = M3ETheme.of(dialogContext).colorScheme;
        final typeScale = M3ETheme.of(dialogContext).typeScale;
        final typed = useTextEditingController();
        useListenable(typed);
        final isConfirmable = confirmPhrase == null || typed.text == confirmPhrase;
        return M3ESurface(
          child: M3EDialog(
            icon: Icon(icon),
            title: title,
            content: confirmPhrase == null
                ? Text(body, style: typeScale.bodyMedium)
                : Column(
                    mainAxisSize: .min,
                    crossAxisAlignment: .stretch,
                    spacing: AppSpacing.lg,
                    children: [
                      Text(body, style: typeScale.bodyMedium),
                      M3ETextFormField(
                        controller: typed,
                        label: 'Type $confirmPhrase to confirm',
                        autofocus: true,
                      ),
                    ],
                  ),
            actions: [
              M3EButton.text(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: const Text('Cancel'),
              ),
              M3EButton.icon(
                onPressed: isConfirmable ? () => Navigator.of(dialogContext).pop(true) : null,
                icon: Icon(confirmIcon ?? icon),
                label: Text(confirmLabel),
                decoration: isDestructive ? destructiveFilled(scheme) : null,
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
      errorReporter.handle(e, stackTrace, context: context, message: errorMessage);
    } else {
      AppNotifications.showError(context, errorMessage ?? userMessage(e));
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
