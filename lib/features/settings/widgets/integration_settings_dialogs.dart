import 'package:ficshelf/core/widgets/m3e_surfaces.dart';
import 'package:ficshelf/core/utils/app_notifications.dart';
import 'package:ficshelf/core/utils/settings.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

Future<void> showBookFusionSettingsDialog(BuildContext context, Settings settings) async {
  await M3EDialog.show<void>(
    context,
    dialog: HookBuilder(
      builder: (dialogContext) {
        final controller = useTextEditingController();
        final formKey = useMemoized(GlobalKey<FormState>.new);
        final scheme = M3ETheme.of(dialogContext).colorScheme;
        final typeScale = M3ETheme.of(dialogContext).typeScale;

        return M3ESurface(
          child: M3EDialog(
            icon: const Icon(M3EIcons.cloud_upload),
            title: 'BookFusion',
            content: Form(
              key: formKey,
              child: Column(
                mainAxisSize: .min,
                crossAxisAlignment: .stretch,
                children: [
                  Text(
                    settings.hasBookFusionApiKey.value
                        ? 'An API key is saved. Enter a new key to replace it.'
                        : 'Enter your BookFusion API key to upload EPUBs.',
                    style: typeScale.bodyMedium,
                  ),
                  const SizedBox(height: 16),
                  // Same field as the AO3 dialog below: M3E chrome plus the
                  // show/hide toggle, instead of a raw TextFormField with
                  // InputDecoration chrome that matched nothing else.
                  M3ETextFormField(
                    controller: controller,
                    label: 'API Key',
                    obscureText: true,
                    showPasswordToggle: true,
                    validator: (value) =>
                        (value?.trim().isEmpty ?? true) ? 'Enter a BookFusion API key' : null,
                  ),
                ],
              ),
            ),
            actions: [
              M3EButton.text(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Cancel'),
              ),
              if (settings.hasBookFusionApiKey.value)
                M3EButton.text(
                  onPressed: () async {
                    await settings.clearBookFusionApiKey();
                    if (dialogContext.mounted) {
                      Navigator.pop(dialogContext);
                      AppNotifications.showInfo(dialogContext, 'BookFusion API key cleared.');
                    }
                  },
                  decoration: M3EButtonDecoration(
                    foregroundColor: WidgetStateProperty.all(scheme.error),
                  ),
                  child: const Text('Clear API Key'),
                ),
              M3EButton.icon(
                onPressed: () async {
                  if (!formKey.currentState!.validate()) return;
                  await settings.saveBookFusionApiKey(controller.text);
                  if (dialogContext.mounted) {
                    Navigator.pop(dialogContext);
                    AppNotifications.showSuccess(dialogContext, 'BookFusion settings saved.');
                  }
                },
                icon: const Icon(M3EIcons.check),
                label: const Text('Save'),
              ),
            ],
          ),
        );
      },
    ),
  );
}

Future<void> showAo3SessionSettingsDialog(BuildContext context, Settings settings) async {
  await M3EDialog.show<void>(
    context,
    dialog: HookBuilder(
      builder: (dialogContext) {
        final controller = useTextEditingController();
        final formKey = useMemoized(GlobalKey<FormState>.new);
        final scheme = M3ETheme.of(dialogContext).colorScheme;
        final typeScale = M3ETheme.of(dialogContext).typeScale;

        return M3ESurface(
          child: M3EDialog(
            icon: const Icon(M3EIcons.key),
            title: 'AO3 Session',
            content: Form(
              key: formKey,
              child: Column(
                mainAxisSize: .min,
                crossAxisAlignment: .stretch,
                children: [
                  Text(
                    settings.hasAo3SessionToken.value
                        ? 'A session token is saved. Enter a new token to replace it.'
                        : 'Enter your AO3 session token to fetch restricted works.',
                    style: typeScale.bodyMedium,
                  ),
                  const SizedBox(height: 16),
                  M3ETextFormField(
                    controller: controller,
                    label: 'Session Token',
                    obscureText: true,
                    showPasswordToggle: true,
                    validator: (value) =>
                        (value?.trim().isEmpty ?? true) ? 'Enter an AO3 session token' : null,
                  ),
                ],
              ),
            ),
            actions: [
              M3EButton.text(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Cancel'),
              ),
              if (settings.hasAo3SessionToken.value)
                M3EButton.text(
                  onPressed: () async {
                    await settings.clearAo3Session();
                    if (dialogContext.mounted) {
                      Navigator.pop(dialogContext);
                      AppNotifications.showInfo(dialogContext, 'AO3 session token cleared.');
                    }
                  },
                  decoration: M3EButtonDecoration(
                    foregroundColor: WidgetStateProperty.all(scheme.error),
                  ),
                  child: const Text('Clear Session'),
                ),
              M3EButton.icon(
                onPressed: () async {
                  if (!formKey.currentState!.validate()) return;
                  await settings.saveAo3Session(controller.text);
                  if (dialogContext.mounted) {
                    Navigator.pop(dialogContext);
                    AppNotifications.showSuccess(dialogContext, 'AO3 session token saved.');
                  }
                },
                icon: const Icon(M3EIcons.check),
                label: const Text('Save'),
              ),
            ],
          ),
        );
      },
    ),
  );
}
