import 'package:ficshelf/core/utils/app_haptics.dart';
import 'package:ficshelf/core/utils/app_notifications.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/utils/settings.dart';
import 'package:ficshelf/core/widgets/m3e_surfaces.dart';
import 'package:ficshelf/features/settings/widgets/integration_sheet.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

Future<void> showBookFusionSettingsSheet(BuildContext context, Settings settings) async {
  await showM3EModalBottomSheet<void>(
    context: context,
    enableDrag: false,
    builder: (context) => _BookFusionSettingsSheet(settings: settings),
  );
}

class _BookFusionSettingsSheet extends HookWidget {
  const new({required this.settings});
  final Settings settings;

  static const _instructions = [
    'Log in at bookfusion.com',
    'Navigate to Settings → API & Integrations',
    'Copy your personal API key and paste below',
  ];

  @override
  Widget build(BuildContext context) {
    final controller = useTextEditingController();
    final formKey = useMemoized(GlobalKey<FormState>.new);
    final isEditing = useState<bool>(false);
    final theme = M3ETheme.of(context);
    final scheme = theme.colorScheme;
    final typeScale = theme.typeScale;

    useListenable(controller);
    final isConfigured = settings.hasBookFusionApiKey.value;
    final inEditMode = !isConfigured || isEditing.value;

    Future<void> save() async {
      if (!formKey.currentState!.validate()) {
        AppHaptics.error();
        return;
      }
      AppHaptics.confirm();
      await settings.saveBookFusionApiKey(controller.text);
      if (context.mounted) {
        Navigator.pop(context);
        AppNotifications.show(context, 'BookFusion settings saved');
      }
    }

    return IntegrationSheet(
      title: 'BookFusion',
      isDirty: inEditMode && controller.text.trim().isNotEmpty,
      inEditMode: inEditMode,
      isConfigured: isConfigured,
      connectedStatus: const ConnectedStatus(),
      onBack: () => isEditing.value = false,
      onDisconnect: () => confirmDisconnect(
        context,
        service: 'BookFusion',
        body: 'Your API key will be removed from this device. You can add it again later.',
        clear: settings.clearBookFusionApiKey,
        clearedMessage: 'BookFusion API key cleared',
      ),
      primary: inEditMode
          ? M3EButton.icon(
              size: .md,
              onPressed: save,
              icon: const Icon(M3EIcons.check, size: AppIconSize.md),
              label: const Text('Save key'),
            )
          : M3EButton.icon(
              style: .tonal,
              size: .md,
              onPressed: () => isEditing.value = true,
              icon: const Icon(M3EIcons.edit, size: AppIconSize.md),
              label: const Text('Change key'),
            ),
      body: inEditMode
          ? Form(
              key: formKey,
              child: Column(
                crossAxisAlignment: .stretch,
                spacing: AppSpacing.md,
                children: [
                  Column(
                    crossAxisAlignment: .start,
                    spacing: AppSpacing.xs,
                    children: [
                      for (final (i, step) in _instructions.indexed)
                        Row(
                          crossAxisAlignment: .start,
                          spacing: AppSpacing.sm,
                          children: [
                            Text(
                              '${i + 1}.',
                              style: typeScale.bodyMedium.copyWith(
                                color: scheme.primary,
                                fontWeight: AppWeight.bold,
                              ),
                            ),
                            Expanded(
                              child: Text(
                                step,
                                style: typeScale.bodyMedium.copyWith(
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                  SecretField(
                    controller: controller,
                    label: isConfigured ? 'New API key' : 'API key',
                    emptyError: 'Enter a BookFusion API key',
                  ),
                ],
              ),
            )
          : Text(
              'EPUB uploads to BookFusion are active on this device.',
              style: typeScale.bodyMedium.copyWith(color: scheme.onSurfaceVariant),
            ),
    );
  }
}
