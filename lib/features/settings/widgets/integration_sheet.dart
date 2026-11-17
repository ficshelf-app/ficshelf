import 'package:ficshelf/core/utils/app_haptics.dart';
import 'package:ficshelf/core/utils/app_notifications.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/utils/destructive_style.dart';
import 'package:ficshelf/core/utils/run_confirmed_action.dart';
import 'package:ficshelf/core/widgets/discard_guard.dart';
import 'package:ficshelf/core/widgets/sheet_chrome.dart';
import 'package:flutter/services.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

const keychainNote = 'Stored securely in your device keychain';

Future<void> pasteFromClipboard(TextEditingController controller) async {
  try {
    final data = await Clipboard.getData('text/plain');
    if (data != null && data.text != null) {
      controller.text = data.text!.trim();
      AppHaptics.select();
    }
  } catch (_) {}
}

Future<void> confirmDisconnect(
  BuildContext context, {
  required String service,
  required String body,
  required Future<void> Function() clear,
  required String clearedMessage,
}) => runConfirmedAction(
  context,
  icon: M3EIcons.link_off,
  title: 'Disconnect $service?',
  body: body,
  confirmLabel: 'Disconnect',
  isDestructive: true,
  action: () async {
    AppHaptics.select();
    await clear();
    if (context.mounted) {
      Navigator.pop(context);
      AppNotifications.showInfo(context, clearedMessage);
    }
  },
);

class IntegrationSheet extends StatelessWidget {
  const new({
    required this.title,
    required this.isDirty,
    required this.inEditMode,
    required this.isConfigured,
    required this.connectedStatus,
    required this.body,
    required this.primary,
    required this.onBack,
    required this.onDisconnect,
    super.key,
  });
  final String title;
  final bool isDirty;
  final bool inEditMode;
  final bool isConfigured;
  final Widget connectedStatus;
  final Widget body;
  final Widget primary;
  final VoidCallback onBack;
  final VoidCallback onDisconnect;

  @override
  Widget build(BuildContext context) {
    final scheme = M3ETheme.of(context).colorScheme;

    return DiscardGuard(
      isDirty: isDirty,
      child: Column(
        mainAxisSize: .min,
        crossAxisAlignment: .stretch,
        children: [
          SheetTitle(title, trailing: inEditMode ? null : connectedStatus),
          Flexible(
            child: SingleChildScrollView(
              padding: const .fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, AppSpacing.lg),
              child: body,
            ),
          ),
          SheetActionBar(
            secondary: inEditMode
                ? (isConfigured
                      ? M3EButton(
                          style: .text,
                          size: .md,
                          onPressed: onBack,
                          child: const Text('Back'),
                        )
                      : null)
                : M3EButton(
                    style: .tonal,
                    size: .md,
                    onPressed: onDisconnect,
                    decoration: destructiveTonal(scheme),
                    child: const Text('Disconnect'),
                  ),
            primary: primary,
          ),
        ],
      ),
    );
  }
}

class SecretField extends StatelessWidget {
  const new({required this.controller, required this.label, required this.emptyError, super.key});
  final TextEditingController controller;
  final String label;
  final String emptyError;

  @override
  Widget build(BuildContext context) {
    return M3ETextFormField(
      controller: controller,
      label: label,
      obscureText: true,
      showPasswordToggle: true,
      supportingText: keychainNote,
      leading: const Icon(M3EIcons.vpn_key),
      trailing: M3EIconButton(
        icon: const Icon(M3EIcons.content_paste, size: AppIconSize.md),
        tooltip: 'Paste from clipboard',
        onPressed: () => pasteFromClipboard(controller),
        variant: .standard,
      ),
      validator: (value) => (value?.trim().isEmpty ?? true) ? emptyError : null,
    );
  }
}

class ConnectedStatus extends StatelessWidget {
  const new({this.label = 'Connected', super.key});
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = M3ETheme.of(context);
    final scheme = theme.colorScheme;

    return Row(
      mainAxisSize: .min,
      spacing: AppSpacing.xs,
      children: [
        Icon(M3EIcons.check_circle, size: AppIconSize.md, color: scheme.success),
        Text(
          label,
          style: theme.typeScale.labelLarge.copyWith(color: scheme.success, fontWeight: .w700),
        ),
      ],
    );
  }
}

class InstructionDisclosure extends StatelessWidget {
  const new({required this.title, required this.steps, required this.initiallyExpanded, super.key});
  final String title;
  final List<String> steps;
  final bool initiallyExpanded;

  @override
  Widget build(BuildContext context) {
    final theme = M3ETheme.of(context);
    final scheme = theme.colorScheme;
    final typeScale = theme.typeScale;

    return M3EList(
      itemCount: 1,
      color: scheme.surfaceContainerHigh,
      initiallyExpanded: initiallyExpanded ? const {0} : const {},
      itemBuilder: (context, _) => M3EListItem(
        headline: title,
        leading: const Icon(M3EIcons.help_outline),
        expanded: M3EExpandableExpanded.content(
          Padding(
            padding: const .fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, AppSpacing.md),
            child: Column(
              crossAxisAlignment: .start,
              spacing: AppSpacing.xs,
              children: [
                for (final (i, step) in steps.indexed)
                  Row(
                    crossAxisAlignment: .start,
                    spacing: AppSpacing.sm,
                    children: [
                      Text(
                        '${i + 1}.',
                        style: typeScale.bodyMedium.copyWith(
                          color: scheme.primary,
                          fontWeight: .w700,
                        ),
                      ),
                      Expanded(
                        child: Text(
                          step,
                          style: typeScale.bodyMedium.copyWith(color: scheme.onSurfaceVariant),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
