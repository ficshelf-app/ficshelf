import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/app_notifications.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/utils/settings.dart';
import 'package:ficshelf/core/widgets/m3e_surfaces.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

/// Presents the BookFusion integration dialog adaptively: as an M3E bottom sheet
/// on compact mobile displays (<600dp width) and as a centered [M3EDialog] on larger viewports.
Future<void> showBookFusionSettingsDialog(BuildContext context, Settings settings) async {
  final width = MediaQuery.sizeOf(context).width;
  if (width < 600) {
    await showM3EModalBottomSheet<void>(
      context: context,
      builder: (dialogContext) => _BookFusionSettingsContent(settings: settings, isSheet: true),
    );
  } else {
    await M3EDialog.show<void>(
      context,
      dialog: M3ESurface(child: _BookFusionSettingsContent(settings: settings, isSheet: false)),
    );
  }
}

/// Presents the AO3 session integration dialog adaptively: as an M3E bottom sheet
/// on compact mobile displays (<600dp width) and as a centered [M3EDialog] on larger viewports.
Future<void> showAo3SessionSettingsDialog(BuildContext context, Settings settings) async {
  final width = MediaQuery.sizeOf(context).width;
  if (width < 600) {
    await showM3EModalBottomSheet<void>(
      context: context,
      builder: (dialogContext) => _Ao3SessionSettingsContent(settings: settings, isSheet: true),
    );
  } else {
    await M3EDialog.show<void>(
      context,
      dialog: M3ESurface(child: _Ao3SessionSettingsContent(settings: settings, isSheet: false)),
    );
  }
}

class _BookFusionSettingsContent extends StatelessWidget {
  final Settings settings;
  final bool isSheet;

  const _BookFusionSettingsContent({required this.settings, required this.isSheet});

  static const _instructions = [
    'Log in at bookfusion.com',
    'Navigate to Settings → API & Integrations',
    'Copy your personal API key and paste below',
  ];

  @override
  Widget build(BuildContext context) {
    return _IntegrationDialogForm(
      settings: settings,
      isSheet: isSheet,
      title: 'BookFusion',
      icon: M3EIcons.cloud_upload,
      isConfigured: settings.hasBookFusionApiKey.value,
      unconfiguredPrompt: 'Enter your BookFusion API key to upload EPUBs.',
      configuredDescription: 'EPUB uploads to BookFusion are active on this device.',
      instructions: _instructions,
      fieldLabel: 'API Key',
      placeholder: 'Paste your API key here...',
      securityNote: 'Stored securely in your device keychain',
      validatorMessage: 'Enter a BookFusion API key',
      clearLabel: 'Clear API Key',
      changeLabel: 'Change Key',
      savedSuccessMessage: 'BookFusion settings saved.',
      clearedSuccessMessage: 'BookFusion API key cleared.',
      onSave: (val) => settings.saveBookFusionApiKey(val),
      onClear: () => settings.clearBookFusionApiKey(),
    );
  }
}

class _Ao3SessionSettingsContent extends StatelessWidget {
  final Settings settings;
  final bool isSheet;

  const _Ao3SessionSettingsContent({required this.settings, required this.isSheet});

  static const _instructions = [
    'Log in at archiveofourown.org in your browser',
    'Open DevTools (F12) → Storage/Application → Cookies',
    'Copy the cookie value for _otw_user_session and paste below',
  ];

  @override
  Widget build(BuildContext context) {
    return _IntegrationDialogForm(
      settings: settings,
      isSheet: isSheet,
      title: 'AO3 Session',
      icon: M3EIcons.vpn_key,
      isConfigured: settings.hasAo3SessionToken.value,
      unconfiguredPrompt: 'Enter your AO3 session token to fetch restricted works.',
      configuredDescription: 'Restricted works access on AO3 is active on this device.',
      instructions: _instructions,
      fieldLabel: 'Session Token',
      placeholder: 'Paste _otw_user_session value...',
      securityNote: 'Stored strictly in on-device secure storage',
      validatorMessage: 'Enter an AO3 session token',
      clearLabel: 'Clear Session',
      changeLabel: 'Change Token',
      savedSuccessMessage: 'AO3 session token saved.',
      clearedSuccessMessage: 'AO3 session token cleared.',
      onSave: (val) => settings.saveAo3Session(val),
      onClear: () => settings.clearAo3Session(),
    );
  }
}

class _IntegrationDialogForm extends HookWidget {
  final Settings settings;
  final bool isSheet;
  final String title;
  final IconData icon;
  final bool isConfigured;
  final String unconfiguredPrompt;
  final String configuredDescription;
  final List<String> instructions;
  final String fieldLabel;
  final String placeholder;
  final String securityNote;
  final String validatorMessage;
  final String clearLabel;
  final String changeLabel;
  final String savedSuccessMessage;
  final String clearedSuccessMessage;
  final Future<void> Function(String value) onSave;
  final Future<void> Function() onClear;

  const _IntegrationDialogForm({
    required this.settings,
    required this.isSheet,
    required this.title,
    required this.icon,
    required this.isConfigured,
    required this.unconfiguredPrompt,
    required this.configuredDescription,
    required this.instructions,
    required this.fieldLabel,
    required this.placeholder,
    required this.securityNote,
    required this.validatorMessage,
    required this.clearLabel,
    required this.changeLabel,
    required this.savedSuccessMessage,
    required this.clearedSuccessMessage,
    required this.onSave,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    final controller = useTextEditingController();
    final formKey = useMemoized(GlobalKey<FormState>.new);
    final isEditing = useState<bool>(false);
    final theme = M3ETheme.of(context);
    final scheme = theme.colorScheme;
    final typeScale = theme.typeScale;

    final inEditMode = !isConfigured || isEditing.value;

    Future<void> pasteFromClipboard() async {
      try {
        final data = await Clipboard.getData('text/plain');
        if (data != null && data.text != null) {
          controller.text = data.text!.trim();
          await HapticFeedback.selectionClick();
        }
      } catch (_) {
        // Silently ignore clipboard exceptions
      }
    }

    Future<void> save() async {
      if (!formKey.currentState!.validate()) {
        HapticFeedback.vibrate();
        return;
      }
      HapticFeedback.mediumImpact();
      await onSave(controller.text);
      if (context.mounted) {
        Navigator.pop(context);
        AppNotifications.showSuccess(context, savedSuccessMessage);
      }
    }

    Future<void> clear() async {
      HapticFeedback.selectionClick();
      await onClear();
      if (context.mounted) {
        Navigator.pop(context);
        AppNotifications.showInfo(context, clearedSuccessMessage);
      }
    }

    final editForm = Form(
      key: formKey,
      child: Column(
        mainAxisSize: .min,
        crossAxisAlignment: .stretch,
        children: [
          _InstructionSteps(steps: instructions),
          const SizedBox(height: AppSpacing.md),
          M3ETextFormField(
            controller: controller,
            label: isConfigured ? 'New $fieldLabel' : fieldLabel,
            obscureText: true,
            showPasswordToggle: true,
            placeholder: placeholder,
            leading: const Icon(M3EIcons.vpn_key),
            trailing: M3EIconButton(
              icon: const Icon(M3EIcons.content_paste, size: 20),
              tooltip: 'Paste from clipboard',
              onPressed: pasteFromClipboard,
              variant: .standard,
            ),
            validator: (value) => (value?.trim().isEmpty ?? true) ? validatorMessage : null,
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Icon(M3EIcons.lock, size: 14, color: scheme.onSurfaceVariant.alphaPercent(70)),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  securityNote,
                  style: typeScale.labelSmall.copyWith(
                    color: scheme.onSurfaceVariant.alphaPercent(70),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );

    final connectedSummary = Column(
      mainAxisSize: .min,
      crossAxisAlignment: .start,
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
          configuredDescription,
          style: typeScale.bodySmall.copyWith(color: scheme.onSurfaceVariant),
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          children: [
            Icon(M3EIcons.lock, size: 14, color: scheme.onSurfaceVariant.alphaPercent(70)),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: Text(
                securityNote,
                style: typeScale.labelSmall.copyWith(
                  color: scheme.onSurfaceVariant.alphaPercent(70),
                ),
              ),
            ),
          ],
        ),
      ],
    );

    if (isSheet) {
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
                    child: Icon(icon, color: scheme.onPrimaryContainer, size: 20),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      title,
                      style: typeScale.titleLarge.copyWith(fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              if (!isConfigured) ...[
                Text(
                  unconfiguredPrompt,
                  style: typeScale.bodyMedium.copyWith(color: scheme.onSurfaceVariant),
                ),
                const SizedBox(height: AppSpacing.md),
              ] else if (isEditing.value) ...[
                Text(
                  'Enter a new $fieldLabel to replace the currently saved one.',
                  style: typeScale.bodyMedium.copyWith(color: scheme.onSurfaceVariant),
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              if (inEditMode) editForm else connectedSummary,
              const SizedBox(height: AppSpacing.lg),
              Row(
                children: [
                  if (!inEditMode) ...[
                    M3EButton.text(
                      onPressed: clear,
                      decoration: M3EButtonDecoration(
                        foregroundColor: WidgetStateProperty.all(scheme.error),
                      ),
                      child: Text(clearLabel),
                    ),
                    const Spacer(),
                    M3EButton.icon(
                      style: M3EButtonStyle.tonal,
                      onPressed: () => isEditing.value = true,
                      icon: const Icon(M3EIcons.edit, size: 16),
                      label: Text(changeLabel),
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

    return M3EDialog(
      icon: Container(
        padding: const .all(AppSpacing.sm),
        decoration: BoxDecoration(color: scheme.primaryContainer, shape: BoxShape.circle),
        child: Icon(icon, color: scheme.onPrimaryContainer, size: 28),
      ),
      title: title,
      subhead: !isConfigured
          ? unconfiguredPrompt
          : isEditing.value
          ? 'Enter a new $fieldLabel to replace the currently saved one.'
          : null,
      content: inEditMode ? editForm : connectedSummary,
      actions: [
        if (!inEditMode) ...[
          M3EButton.text(
            onPressed: clear,
            decoration: M3EButtonDecoration(foregroundColor: WidgetStateProperty.all(scheme.error)),
            child: Text(clearLabel),
          ),
          M3EButton.icon(
            style: M3EButtonStyle.tonal,
            onPressed: () => isEditing.value = true,
            icon: const Icon(M3EIcons.edit, size: 16),
            label: Text(changeLabel),
          ),
        ] else ...[
          if (isConfigured)
            M3EButton.text(onPressed: () => isEditing.value = false, child: const Text('Back')),
          M3EButton.icon(
            onPressed: save,
            icon: const Icon(M3EIcons.check),
            label: const Text('Save'),
          ),
        ],
      ],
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
