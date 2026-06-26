import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/components/custom/custom_dialog.dart';
import 'package:ficshelf/components/fields/password_form_field.dart';
import 'package:ficshelf/models/integration_settings.dart';
import 'package:ficshelf/utils/app_notifications.dart';
import 'package:ficshelf/utils/settings.dart';
import 'package:flutter/material.dart';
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
          body: settings.bookFusion.value.hasApiKey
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
          tertiaryActionLabel: settings.bookFusion.value.hasApiKey ? 'Clear API Key' : null,
          tertiaryActionIcon: Icons.delete_outline_rounded,
          isTertiaryDestructive: true,
          onTertiaryAction: settings.bookFusion.value.hasApiKey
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

Future<void> showKindleEmailSettingsDialog(BuildContext context, Settings settings) async {
  final current = settings.kindleEmail.value;

  await showDialog<void>(
    context: context,
    builder: (context) => HookBuilder(
      builder: (context) {
        final senderController = useTextEditingController(text: current.senderEmail);
        final hostController = useTextEditingController(text: current.smtpHost);
        final portController = useTextEditingController(text: current.smtpPort.toString());
        final passwordController = useTextEditingController();
        final kindleController = useTextEditingController(text: current.kindleEmail);
        final formKey = useMemoized(GlobalKey<FormState>.new);
        final smtpSecurity = useState(current.smtpSecurity);

        return CustomDialog(
          icon: Icons.email_rounded,
          title: 'Kindle Email',
          body: current.hasPassword
              ? 'SMTP credentials are saved. Leave password blank to keep the existing password.'
              : 'Enter custom SMTP details and your Kindle email address.',
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: .min,
              children: [
                TextFormField(
                  controller: senderController,
                  decoration: const InputDecoration(
                    labelText: 'Sender Email',
                    prefixIcon: Icon(Icons.alternate_email_rounded),
                  ),
                  keyboardType: .emailAddress,
                  validator: _requiredEmail,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: hostController,
                  decoration: const InputDecoration(
                    labelText: 'SMTP Host',
                    prefixIcon: Icon(Icons.dns_rounded),
                  ),
                  validator: (value) => (value?.trim().isEmpty ?? true) ? 'Enter SMTP host' : null,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    TextFormField(
                      controller: portController,
                      decoration: const InputDecoration(
                        labelText: 'Port',
                        prefixIcon: Icon(Icons.numbers_rounded),
                      ),
                      keyboardType: .number,
                      validator: (value) {
                        final port = int.tryParse(value?.trim() ?? '');
                        if (port == null || port <= 0) return 'Invalid port';
                        return null;
                      },
                    ).expanded(),
                    const SizedBox(width: 12),
                    DropdownButtonFormField<SmtpSecurity>(
                      initialValue: smtpSecurity.value,
                      decoration: const InputDecoration(labelText: 'Security'),
                      items: [
                        for (final security in SmtpSecurity.values)
                          DropdownMenuItem(value: security, child: Text(security.label)),
                      ],
                      onChanged: (value) {
                        if (value != null) smtpSecurity.value = value;
                      },
                    ).expanded(),
                  ],
                ),
                const SizedBox(height: 12),
                PasswordFormField(
                  controller: passwordController,
                  labelText: current.hasPassword ? 'SMTP Password (unchanged)' : 'SMTP Password',
                  validator: (value) {
                    if (!current.hasPassword && (value?.trim().isEmpty ?? true)) {
                      return 'Enter SMTP password';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: kindleController,
                  decoration: const InputDecoration(
                    labelText: 'Kindle Email',
                    prefixIcon: Icon(Icons.tablet_mac_rounded),
                  ),
                  keyboardType: .emailAddress,
                  validator: _requiredEmail,
                ),
              ],
            ),
          ),
          primaryActionLabel: 'Save',
          primaryActionIcon: Icons.check_rounded,
          onPrimaryAction: () async {
            if (!formKey.currentState!.validate()) return;
            await settings.saveKindleEmailSettings(
              KindleEmailSettings(
                senderEmail: senderController.text,
                smtpHost: hostController.text,
                smtpPort: int.parse(portController.text.trim()),
                smtpSecurity: smtpSecurity.value,
                kindleEmail: kindleController.text,
                hasPassword: current.hasPassword || passwordController.text.trim().isNotEmpty,
              ),
              password: passwordController.text,
            );
            if (context.mounted) {
              Navigator.pop(context);
              AppNotifications.showSuccess(context, 'Kindle email settings saved.');
            }
          },
          secondaryActionLabel: 'Cancel',
          onSecondaryAction: () => Navigator.pop(context),
          tertiaryActionLabel: _hasAnyKindleSettings(current) ? 'Clear Kindle Settings' : null,
          tertiaryActionIcon: Icons.delete_outline_rounded,
          isTertiaryDestructive: true,
          onTertiaryAction: _hasAnyKindleSettings(current)
              ? () async {
                  await settings.clearKindleEmailSettings();
                  if (context.mounted) {
                    Navigator.pop(context);
                    AppNotifications.showInfo(context, 'Kindle email settings cleared.');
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
          body: settings.ao3.value.hasSession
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
          tertiaryActionLabel: settings.ao3.value.hasSession ? 'Clear Session' : null,
          tertiaryActionIcon: Icons.delete_outline_rounded,
          isTertiaryDestructive: true,
          onTertiaryAction: settings.ao3.value.hasSession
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

String? _requiredEmail(String? value) {
  final trimmed = value?.trim() ?? '';
  if (trimmed.isEmpty) return 'Enter an email address';
  if (!trimmed.contains('@')) return 'Enter a valid email address';
  return null;
}

bool _hasAnyKindleSettings(KindleEmailSettings settings) {
  return settings.senderEmail.isNotEmpty ||
      settings.smtpHost.isNotEmpty ||
      settings.kindleEmail.isNotEmpty ||
      settings.hasPassword ||
      settings.smtpPort != KindleEmailSettings.empty.smtpPort ||
      settings.smtpSecurity != KindleEmailSettings.empty.smtpSecurity;
}
