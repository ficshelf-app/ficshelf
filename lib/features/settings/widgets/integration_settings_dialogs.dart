import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/app_notifications.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/utils/settings.dart';
import 'package:ficshelf/core/widgets/m3e_surfaces.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

Future<void> showBookFusionSettingsDialog(BuildContext context, Settings settings) async {
  await showM3EModalBottomSheet<void>(
    context: context,
    builder: (context) => _BookFusionSettingsSheet(settings: settings),
  );
}

Future<void> showAo3SessionSettingsDialog(BuildContext context, Settings settings) async {
  await showM3EModalBottomSheet<void>(
    context: context,
    builder: (context) => _Ao3SessionSettingsSheet(settings: settings),
  );
}

Future<void> _pasteFromClipboard(TextEditingController controller) async {
  try {
    final data = await Clipboard.getData('text/plain');
    if (data != null && data.text != null) {
      controller.text = data.text!.trim();
      await HapticFeedback.selectionClick();
    }
  } catch (_) {}
}

class _BookFusionSettingsSheet extends HookWidget {
  final Settings settings;

  const _BookFusionSettingsSheet({required this.settings});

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

    final isConfigured = settings.hasBookFusionApiKey.value;
    final inEditMode = !isConfigured || isEditing.value;

    Future<void> save() async {
      if (!formKey.currentState!.validate()) {
        HapticFeedback.vibrate();
        return;
      }
      HapticFeedback.mediumImpact();
      await settings.saveBookFusionApiKey(controller.text);
      if (context.mounted) {
        Navigator.pop(context);
        AppNotifications.showSuccess(context, 'BookFusion settings saved.');
      }
    }

    Future<void> clear() async {
      HapticFeedback.selectionClick();
      await settings.clearBookFusionApiKey();
      if (context.mounted) {
        Navigator.pop(context);
        AppNotifications.showInfo(context, 'BookFusion API key cleared.');
      }
    }

    return Container(
      padding: EdgeInsets.only(
        left: AppSpacing.lg,
        right: AppSpacing.lg,
        top: AppSpacing.sm,
        bottom: MediaQuery.paddingOf(context).bottom + AppSpacing.lg,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: .min,
          crossAxisAlignment: .stretch,
          children: [
            Row(
              children: [
                Container(
                  padding: const .all(AppSpacing.xs + 2),
                  decoration: BoxDecoration(
                    color: scheme.primaryContainer,
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                  child: Icon(M3EIcons.cloud_upload, color: scheme.onPrimaryContainer, size: 20),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    'BookFusion',
                    style: typeScale.titleLarge.copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            if (!isConfigured) ...[
              Text(
                'Enter your BookFusion API key to upload EPUBs.',
                style: typeScale.bodyMedium.copyWith(color: scheme.onSurfaceVariant),
              ),
              const SizedBox(height: AppSpacing.md),
            ] else if (isEditing.value) ...[
              Text(
                'Enter a new API Key to replace the currently saved one.',
                style: typeScale.bodyMedium.copyWith(color: scheme.onSurfaceVariant),
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            if (inEditMode)
              Form(
                key: formKey,
                child: Column(
                  mainAxisSize: .min,
                  crossAxisAlignment: .stretch,
                  children: [
                    const _InstructionSteps(steps: _instructions),
                    const SizedBox(height: AppSpacing.md),
                    M3ETextFormField(
                      controller: controller,
                      label: isConfigured ? 'New API Key' : 'API Key',
                      obscureText: true,
                      showPasswordToggle: true,
                      placeholder: 'Paste your API key here...',
                      leading: const Icon(M3EIcons.vpn_key),
                      trailing: M3EIconButton(
                        icon: const Icon(M3EIcons.content_paste, size: 20),
                        tooltip: 'Paste from clipboard',
                        onPressed: () => _pasteFromClipboard(controller),
                        variant: .standard,
                      ),
                      validator: (value) =>
                          (value?.trim().isEmpty ?? true) ? 'Enter a BookFusion API key' : null,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Row(
                      children: [
                        Icon(
                          M3EIcons.lock,
                          size: 14,
                          color: scheme.onSurfaceVariant.alphaPercent(70),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Expanded(
                          child: Text(
                            'Stored securely in your device keychain',
                            style: typeScale.labelSmall.copyWith(
                              color: scheme.onSurfaceVariant.alphaPercent(70),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              )
            else
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(M3EIcons.check_circle, size: 18, color: scheme.success),
                      const SizedBox(width: AppSpacing.xs),
                      Text(
                        'Connected & Active',
                        style: typeScale.titleSmall.copyWith(
                          color: scheme.success,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'EPUB uploads to BookFusion are active on this device.',
                    style: typeScale.bodySmall.copyWith(color: scheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    children: [
                      Icon(
                        M3EIcons.lock,
                        size: 14,
                        color: scheme.onSurfaceVariant.alphaPercent(70),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: Text(
                          'Stored securely in your device keychain',
                          style: typeScale.labelSmall.copyWith(
                            color: scheme.onSurfaceVariant.alphaPercent(70),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            const SizedBox(height: AppSpacing.lg),
            Row(
              children: [
                if (!inEditMode) ...[
                  M3EButton.text(
                    onPressed: clear,
                    decoration: M3EButtonDecoration(
                      foregroundColor: WidgetStateProperty.all(scheme.error),
                    ),
                    child: const Text('Clear API Key'),
                  ),
                  const Spacer(),
                  M3EButton.icon(
                    style: M3EButtonStyle.tonal,
                    onPressed: () => isEditing.value = true,
                    icon: const Icon(M3EIcons.edit, size: 16),
                    label: const Text('Change Key'),
                  ),
                ] else ...[
                  if (isConfigured) ...[
                    M3EButton.text(
                      onPressed: () => isEditing.value = false,
                      child: const Text('Back'),
                    ),
                    const Spacer(),
                  ] else
                    const Spacer(),
                  M3EButton.icon(
                    onPressed: save,
                    icon: const Icon(M3EIcons.check),
                    label: const Text('Save'),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Ao3SessionSettingsSheet extends HookWidget {
  final Settings settings;

  const _Ao3SessionSettingsSheet({required this.settings});

  static const _instructions = [
    'Log in at archiveofourown.org in your browser',
    'Open DevTools (F12) → Storage/Application → Cookies',
    'Copy the cookie value for _otw_user_session and paste below',
  ];

  @override
  Widget build(BuildContext context) {
    final controller = useTextEditingController();
    final formKey = useMemoized(GlobalKey<FormState>.new);
    final isEditing = useState<bool>(false);
    final theme = M3ETheme.of(context);
    final scheme = theme.colorScheme;
    final typeScale = theme.typeScale;

    final isConfigured = settings.hasAo3SessionToken.value;
    final inEditMode = !isConfigured || isEditing.value;

    Future<void> save() async {
      if (!formKey.currentState!.validate()) {
        HapticFeedback.vibrate();
        return;
      }
      HapticFeedback.mediumImpact();
      await settings.saveAo3Session(controller.text);
      if (context.mounted) {
        Navigator.pop(context);
        AppNotifications.showSuccess(context, 'AO3 session token saved.');
      }
    }

    Future<void> clear() async {
      HapticFeedback.selectionClick();
      await settings.clearAo3Session();
      if (context.mounted) {
        Navigator.pop(context);
        AppNotifications.showInfo(context, 'AO3 session token cleared.');
      }
    }

    return Container(
      padding: EdgeInsets.only(
        left: AppSpacing.lg,
        right: AppSpacing.lg,
        top: AppSpacing.sm,
        bottom: MediaQuery.paddingOf(context).bottom + AppSpacing.lg,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: .min,
          crossAxisAlignment: .stretch,
          children: [
            Row(
              children: [
                Container(
                  padding: const .all(AppSpacing.xs + 2),
                  decoration: BoxDecoration(
                    color: scheme.primaryContainer,
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                  child: Icon(M3EIcons.vpn_key, color: scheme.onPrimaryContainer, size: 20),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    'AO3 Session',
                    style: typeScale.titleLarge.copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            if (!isConfigured) ...[
              Text(
                'Enter your AO3 session token to fetch restricted works.',
                style: typeScale.bodyMedium.copyWith(color: scheme.onSurfaceVariant),
              ),
              const SizedBox(height: AppSpacing.md),
            ] else if (isEditing.value) ...[
              Text(
                'Enter a new Session Token to replace the currently saved one.',
                style: typeScale.bodyMedium.copyWith(color: scheme.onSurfaceVariant),
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            if (inEditMode)
              Form(
                key: formKey,
                child: Column(
                  mainAxisSize: .min,
                  crossAxisAlignment: .stretch,
                  children: [
                    const _InstructionSteps(steps: _instructions),
                    const SizedBox(height: AppSpacing.md),
                    M3ETextFormField(
                      controller: controller,
                      label: isConfigured ? 'New Session Token' : 'Session Token',
                      obscureText: true,
                      showPasswordToggle: true,
                      placeholder: 'Paste _otw_user_session value...',
                      leading: const Icon(M3EIcons.vpn_key),
                      trailing: M3EIconButton(
                        icon: const Icon(M3EIcons.content_paste, size: 20),
                        tooltip: 'Paste from clipboard',
                        onPressed: () => _pasteFromClipboard(controller),
                        variant: .standard,
                      ),
                      validator: (value) =>
                          (value?.trim().isEmpty ?? true) ? 'Enter an AO3 session token' : null,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Row(
                      children: [
                        Icon(
                          M3EIcons.lock,
                          size: 14,
                          color: scheme.onSurfaceVariant.alphaPercent(70),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Expanded(
                          child: Text(
                            'Stored strictly in on-device secure storage',
                            style: typeScale.labelSmall.copyWith(
                              color: scheme.onSurfaceVariant.alphaPercent(70),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              )
            else
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(M3EIcons.check_circle, size: 18, color: scheme.success),
                      const SizedBox(width: AppSpacing.xs),
                      Text(
                        'Connected & Active',
                        style: typeScale.titleSmall.copyWith(
                          color: scheme.success,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Restricted works access on AO3 is active on this device.',
                    style: typeScale.bodySmall.copyWith(color: scheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    children: [
                      Icon(
                        M3EIcons.lock,
                        size: 14,
                        color: scheme.onSurfaceVariant.alphaPercent(70),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: Text(
                          'Stored strictly in on-device secure storage',
                          style: typeScale.labelSmall.copyWith(
                            color: scheme.onSurfaceVariant.alphaPercent(70),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            const SizedBox(height: AppSpacing.lg),
            Row(
              children: [
                if (!inEditMode) ...[
                  M3EButton.text(
                    onPressed: clear,
                    decoration: M3EButtonDecoration(
                      foregroundColor: WidgetStateProperty.all(scheme.error),
                    ),
                    child: const Text('Clear Session'),
                  ),
                  const Spacer(),
                  M3EButton.icon(
                    style: M3EButtonStyle.tonal,
                    onPressed: () => isEditing.value = true,
                    icon: const Icon(M3EIcons.edit, size: 16),
                    label: const Text('Change Token'),
                  ),
                ] else ...[
                  if (isConfigured) ...[
                    M3EButton.text(
                      onPressed: () => isEditing.value = false,
                      child: const Text('Back'),
                    ),
                    const Spacer(),
                  ] else
                    const Spacer(),
                  M3EButton.icon(
                    onPressed: save,
                    icon: const Icon(M3EIcons.check),
                    label: const Text('Save'),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _InstructionSteps extends StatelessWidget {
  final List<String> steps;

  const _InstructionSteps({required this.steps});

  @override
  Widget build(BuildContext context) {
    final theme = M3ETheme.of(context);
    final scheme = theme.colorScheme;
    final typeScale = theme.typeScale;

    return Column(
      crossAxisAlignment: .start,
      children: [
        for (int i = 0; i < steps.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.xs),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 18,
                  height: 18,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: scheme.primary.alphaPercent(12),
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    '${i + 1}',
                    style: typeScale.labelSmall.copyWith(
                      color: scheme.primary,
                      fontWeight: FontWeight.w700,
                      fontSize: 10,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    steps[i],
                    style: typeScale.bodySmall.copyWith(
                      color: scheme.onSurfaceVariant,
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
