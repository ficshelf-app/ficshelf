import 'package:ficshelf/core/widgets/custom_dialog.dart';
import 'package:ficshelf/core/widgets/fields/password_form_field.dart';
import 'package:ficshelf/core/utils/app_notifications.dart';
import 'package:ficshelf/core/utils/settings.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

Future<void> showBookFusionSettingsDialog(BuildContext context, Settings settings) async {
  await showDialog<void>(
    context: context,
    builder: (context) => HookBuilder(
      builder: (context) {
        final controller = useTextEditingController();
        final formKey = useMemoized(GlobalKey<FormState>.new);

        return CustomDialog(
          icon: Icons.cloud_upload_rounded,
          title: 'BookFusion',
          body: settings.hasBookFusionApiKey.value
              ? 'An API key is saved. Enter a new key to replace it.'
              : 'Enter your BookFusion API key to upload EPUBs.',
          content: Form(
            key: formKey,
            child: TextFormField(
              controller: controller,
              decoration: const InputDecoration(
                labelText: 'API Key',
                prefixIcon: Icon(Icons.key_rounded),
              ),
              obscureText: true,
              validator: (value) =>
                  (value?.trim().isEmpty ?? true) ? 'Enter a BookFusion API key' : null,
            ),
          ),
          primaryActionLabel: 'Save',
          primaryActionIcon: Icons.check_rounded,
          onPrimaryAction: () async {
            if (!formKey.currentState!.validate()) return;
            await settings.saveBookFusionApiKey(controller.text);
            if (context.mounted) {
              Navigator.pop(context);
              AppNotifications.showSuccess(context, 'BookFusion settings saved.');
            }
          },
          secondaryActionLabel: 'Cancel',
          onSecondaryAction: () => Navigator.pop(context),
          tertiaryActionLabel: settings.hasBookFusionApiKey.value ? 'Clear API Key' : null,
          tertiaryActionIcon: Icons.delete_outline_rounded,
          isTertiaryDestructive: true,
          onTertiaryAction: settings.hasBookFusionApiKey.value
              ? () async {
                  await settings.clearBookFusionApiKey();
                  if (context.mounted) {
                    Navigator.pop(context);
                    AppNotifications.showInfo(context, 'BookFusion API key cleared.');
                  }
                }
              : null,
        );
      },
    ),
  );
}

Future<void> showAo3SessionSettingsDialog(BuildContext context, Settings settings) async {
  await showDialog<void>(
    context: context,
    builder: (context) => HookBuilder(
      builder: (context) {
        final controller = useTextEditingController();
        final formKey = useMemoized(GlobalKey<FormState>.new);

        return CustomDialog(
          icon: Icons.key_rounded,
          title: 'AO3 Session',
          body: settings.hasAo3SessionToken.value
              ? 'A session token is saved. Enter a new token to replace it.'
              : 'Enter your AO3 session token to fetch restricted works.',
          content: Form(
            key: formKey,
            child: PasswordFormField(
              controller: controller,
              labelText: 'Session Token',
              validator: (value) =>
                  (value?.trim().isEmpty ?? true) ? 'Enter an AO3 session token' : null,
            ),
          ),
          primaryActionLabel: 'Save',
          primaryActionIcon: Icons.check_rounded,
          onPrimaryAction: () async {
            if (!formKey.currentState!.validate()) return;
            await settings.saveAo3Session(controller.text);
            if (context.mounted) {
              Navigator.pop(context);
              AppNotifications.showSuccess(context, 'AO3 session token saved.');
            }
          },
          secondaryActionLabel: 'Cancel',
          onSecondaryAction: () => Navigator.pop(context),
          tertiaryActionLabel: settings.hasAo3SessionToken.value ? 'Clear Session' : null,
          tertiaryActionIcon: Icons.delete_outline_rounded,
          isTertiaryDestructive: true,
          onTertiaryAction: settings.hasAo3SessionToken.value
              ? () async {
                  await settings.clearAo3Session();
                  if (context.mounted) {
                    Navigator.pop(context);
                    AppNotifications.showInfo(context, 'AO3 session token cleared.');
                  }
                }
              : null,
        );
      },
    ),
  );
}
