import 'dart:async';

import 'package:ficfetch/ficfetch.dart';
import 'package:ficshelf/core/utils/app_notifications.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/utils/destructive_style.dart';
import 'package:ficshelf/core/utils/run_confirmed_action.dart';
import 'package:ficshelf/core/utils/settings.dart';
import 'package:ficshelf/core/widgets/discard_guard.dart';
import 'package:ficshelf/core/widgets/m3e_surfaces.dart';
import 'package:ficshelf/core/widgets/sheet_chrome.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/services/metadata_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

Future<void> showBookFusionSettingsDialog(BuildContext context, Settings settings) async {
  await showM3EModalBottomSheet<void>(
    context: context,
    enableDrag: false,
    builder: (context) => _BookFusionSettingsSheet(settings: settings),
  );
}

Future<void> showAo3SessionSettingsDialog(
  BuildContext context,
  Settings settings, {
  MetadataService? metadataService,
}) async {
  await showM3EModalBottomSheet<void>(
    context: context,
    enableDrag: false,
    builder: (context) =>
        _Ao3SessionSettingsSheet(settings: settings, metadataService: metadataService),
  );
}

const _keychainNote = 'Stored securely in your device keychain';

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
        unawaited(HapticFeedback.vibrate());
        return;
      }
      unawaited(HapticFeedback.mediumImpact());
      await settings.saveBookFusionApiKey(controller.text);
      if (context.mounted) {
        Navigator.pop(context);
        AppNotifications.showSuccess(context, 'BookFusion settings saved.');
      }
    }

    Future<void> clear() => runConfirmedAction(
      context,
      icon: M3EIcons.link_off,
      title: 'Disconnect BookFusion?',
      body: 'Your API key will be removed from this device. You can add it again later.',
      confirmLabel: 'Disconnect',
      isDestructive: true,
      action: () async {
        unawaited(HapticFeedback.selectionClick());
        await settings.clearBookFusionApiKey();
        if (context.mounted) {
          Navigator.pop(context);
          AppNotifications.showInfo(context, 'BookFusion API key cleared.');
        }
      },
    );

    return DiscardGuard(
      isDirty: inEditMode && controller.text.trim().isNotEmpty,
      child: Column(
        mainAxisSize: .min,
        crossAxisAlignment: .stretch,
        children: [
          SheetTitle('BookFusion', trailing: inEditMode ? null : const _ConnectedStatus()),
          Flexible(
            child: SingleChildScrollView(
              padding: const .fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, AppSpacing.lg),
              child: inEditMode
                  ? Form(
                      key: formKey,
                      child: Column(
                        crossAxisAlignment: .stretch,
                        spacing: AppSpacing.md,
                        children: [
                          _InstructionDisclosure(
                            title: 'Where do I find my key?',
                            steps: _instructions,
                            initiallyExpanded: !isConfigured,
                          ),
                          M3ETextFormField(
                            controller: controller,
                            label: isConfigured ? 'New API Key' : 'API Key',
                            obscureText: true,
                            showPasswordToggle: true,
                            supportingText: _keychainNote,
                            leading: const Icon(M3EIcons.vpn_key),
                            trailing: M3EIconButton(
                              icon: const Icon(M3EIcons.content_paste, size: AppIconSize.md),
                              tooltip: 'Paste from clipboard',
                              onPressed: () => _pasteFromClipboard(controller),
                              variant: .standard,
                            ),
                            validator: (value) => (value?.trim().isEmpty ?? true)
                                ? 'Enter a BookFusion API key'
                                : null,
                          ),
                        ],
                      ),
                    )
                  : Text(
                      'EPUB uploads to BookFusion are active on this device.',
                      style: typeScale.bodyMedium.copyWith(color: scheme.onSurfaceVariant),
                    ),
            ),
          ),
          SheetActionBar(
            secondary: inEditMode
                ? (isConfigured
                      ? M3EButton(
                          style: .text,
                          size: .md,
                          onPressed: () => isEditing.value = false,
                          child: const Text('Back'),
                        )
                      : null)
                : M3EButton(
                    style: .tonal,
                    size: .md,
                    onPressed: clear,
                    decoration: destructiveTonal(scheme),
                    child: const Text('Disconnect'),
                  ),
            primary: inEditMode
                ? M3EButton.icon(
                    size: .md,
                    onPressed: save,
                    icon: const Icon(M3EIcons.check, size: AppIconSize.md),
                    label: const Text('Save Key'),
                  )
                : M3EButton.icon(
                    style: .tonal,
                    size: .md,
                    onPressed: () => isEditing.value = true,
                    icon: const Icon(M3EIcons.edit, size: AppIconSize.md),
                    label: const Text('Change Key'),
                  ),
          ),
        ],
      ),
    );
  }
}

enum _Ao3AuthMode { account, token }

class _Ao3SessionSettingsSheet extends HookWidget {
  const new({required this.settings, this.metadataService});
  final Settings settings;
  final MetadataService? metadataService;

  static const _instructions = [
    'Log in at archiveofourown.org in your browser',
    'Open DevTools (F12) → Storage/Application → Cookies',
    'Copy the cookie value for _otwarchive_session and paste below',
  ];

  @override
  Widget build(BuildContext context) {
    final usernameController = useTextEditingController(text: settings.ao3Username.value ?? '');
    final passwordController = useTextEditingController();
    final tokenController = useTextEditingController();
    final accountFormKey = useMemoized(GlobalKey<FormState>.new);
    final tokenFormKey = useMemoized(GlobalKey<FormState>.new);
    final isEditing = useState<bool>(false);
    final isLoading = useState<bool>(false);
    final authMode = useState<_Ao3AuthMode>(
      settings.hasAo3Credentials.value || !settings.hasAo3SessionToken.value
          ? _Ao3AuthMode.account
          : _Ao3AuthMode.token,
    );

    final theme = M3ETheme.of(context);
    final scheme = theme.colorScheme;
    final typeScale = theme.typeScale;

    useListenable(Listenable.merge([usernameController, passwordController, tokenController]));
    final isConfigured = settings.hasAo3SessionToken.value;
    final inEditMode = !isConfigured || isEditing.value;
    final hasCredentials = settings.hasAo3Credentials.value;
    final resolvedMetadataService =
        metadataService ??
        (getIt.isRegistered<MetadataService>() ? getIt<MetadataService>() : null);

    Future<void> saveAccount() async {
      if (!accountFormKey.currentState!.validate()) {
        unawaited(HapticFeedback.vibrate());
        return;
      }
      final username = usernameController.text.trim();
      final password = passwordController.text.trim();

      isLoading.value = true;
      try {
        if (resolvedMetadataService != null) {
          final session = await resolvedMetadataService.loginAo3(
            username: username,
            password: password,
          );
          if (context.mounted) {
            TextInput.finishAutofillContext();
            unawaited(HapticFeedback.mediumImpact());
            Navigator.pop(context);
            AppNotifications.showSuccess(
              context,
              session.username != null
                  ? 'Connected to AO3 as @${session.username}.'
                  : 'Connected to AO3 successfully.',
            );
          }
        } else {
          await settings.saveAo3Credentials(username: username, password: password);
          await settings.saveAo3Session('token-$username', username);
          if (context.mounted) {
            TextInput.finishAutofillContext();
            unawaited(HapticFeedback.mediumImpact());
            Navigator.pop(context);
            AppNotifications.showSuccess(context, 'AO3 credentials saved.');
          }
        }
      } on AuthFailedError catch (e) {
        if (context.mounted) {
          unawaited(HapticFeedback.vibrate());
          AppNotifications.showError(context, e.message);
        }
      } on FetchError catch (e) {
        if (context.mounted) {
          unawaited(HapticFeedback.vibrate());
          AppNotifications.showError(context, 'Network error: ${e.message}');
        }
      } catch (e) {
        if (context.mounted) {
          unawaited(HapticFeedback.vibrate());
          AppNotifications.showError(context, 'Unable to log in to AO3. Check credentials.');
        }
      } finally {
        isLoading.value = false;
      }
    }

    Future<void> saveToken() async {
      if (!tokenFormKey.currentState!.validate()) {
        unawaited(HapticFeedback.vibrate());
        return;
      }
      unawaited(HapticFeedback.mediumImpact());
      await settings.saveAo3Session(tokenController.text);
      await settings.clearAo3Credentials();
      if (context.mounted) {
        Navigator.pop(context);
        AppNotifications.showSuccess(context, 'AO3 session token saved.');
      }
    }

    Future<void> clear() => runConfirmedAction(
      context,
      icon: M3EIcons.link_off,
      title: 'Disconnect AO3?',
      body: 'Your AO3 session will be removed from this device. You can sign in again later.',
      confirmLabel: 'Disconnect',
      isDestructive: true,
      action: () async {
        unawaited(HapticFeedback.selectionClick());
        await settings.clearAo3Session();
        if (context.mounted) {
          Navigator.pop(context);
          AppNotifications.showInfo(context, 'AO3 session cleared.');
        }
      },
    );

    final isAccountMode = authMode.value == _Ao3AuthMode.account;
    final connectedMessage = hasCredentials && settings.ao3Username.value != null
        ? 'Connected as @${settings.ao3Username.value}. Restricted works are available and your session renews automatically.'
        : 'Restricted works access on AO3 is active on this device.';

    return DiscardGuard(
      isDirty:
          inEditMode &&
          (passwordController.text.isNotEmpty ||
              tokenController.text.isNotEmpty ||
              usernameController.text != (settings.ao3Username.value ?? '')),
      child: Column(
        mainAxisSize: .min,
        crossAxisAlignment: .stretch,
        children: [
          SheetTitle(
            'AO3 Session',
            trailing: inEditMode
                ? null
                : _ConnectedStatus(label: hasCredentials ? 'Auto-Renew Active' : 'Connected'),
          ),
          Flexible(
            child: SingleChildScrollView(
              padding: const .fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, AppSpacing.lg),
              child: !inEditMode
                  ? Text(
                      connectedMessage,
                      style: typeScale.bodyMedium.copyWith(color: scheme.onSurfaceVariant),
                    )
                  : Column(
                      crossAxisAlignment: .stretch,
                      spacing: AppSpacing.md,
                      children: [
                        M3EButtonGroup(
                          type: .connected,
                          size: .xs,
                          selectionRequired: true,
                          haptic: .light,
                          actions: const [
                            M3EButtonGroupAction(label: Text('AO3 Account')),
                            M3EButtonGroupAction(label: Text('Session Token')),
                          ],
                          selectedIndex: authMode.value.index,
                          onSelectedIndexChanged: (index) {
                            if (index != null) authMode.value = _Ao3AuthMode.values[index];
                          },
                        ),
                        if (isAccountMode)
                          Form(
                            key: accountFormKey,
                            child: AutofillGroup(
                              child: Column(
                                crossAxisAlignment: .stretch,
                                spacing: AppSpacing.md,
                                children: [
                                  M3ETextFormField(
                                    controller: usernameController,
                                    label: 'Username or Email',
                                    leading: const Icon(M3EIcons.person),
                                    autofillHints: const [AutofillHints.username],
                                    validator: (value) => (value?.trim().isEmpty ?? true)
                                        ? 'Enter your AO3 username'
                                        : null,
                                  ),
                                  M3ETextFormField(
                                    controller: passwordController,
                                    label: 'Password',
                                    obscureText: true,
                                    showPasswordToggle: true,
                                    supportingText: _keychainNote,
                                    leading: const Icon(M3EIcons.lock),
                                    autofillHints: const [AutofillHints.password],
                                    validator: (value) => (value?.trim().isEmpty ?? true)
                                        ? 'Enter your AO3 password'
                                        : null,
                                  ),
                                ],
                              ),
                            ),
                          )
                        else
                          Form(
                            key: tokenFormKey,
                            child: Column(
                              crossAxisAlignment: .stretch,
                              spacing: AppSpacing.md,
                              children: [
                                _InstructionDisclosure(
                                  title: 'Where do I find my token?',
                                  steps: _instructions,
                                  initiallyExpanded: !isConfigured,
                                ),
                                M3ETextFormField(
                                  controller: tokenController,
                                  label: isConfigured ? 'New Session Token' : 'Session Token',
                                  obscureText: true,
                                  showPasswordToggle: true,
                                  supportingText: _keychainNote,
                                  leading: const Icon(M3EIcons.vpn_key),
                                  trailing: M3EIconButton(
                                    icon: const Icon(M3EIcons.content_paste, size: AppIconSize.md),
                                    tooltip: 'Paste from clipboard',
                                    onPressed: () => _pasteFromClipboard(tokenController),
                                    variant: .standard,
                                  ),
                                  validator: (value) => (value?.trim().isEmpty ?? true)
                                      ? 'Enter an AO3 session token'
                                      : null,
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
            ),
          ),
          SheetActionBar(
            secondary: inEditMode
                ? (isConfigured
                      ? M3EButton(
                          style: .text,
                          size: .md,
                          onPressed: () => isEditing.value = false,
                          child: const Text('Back'),
                        )
                      : null)
                : M3EButton(
                    style: .tonal,
                    size: .md,
                    onPressed: clear,
                    decoration: destructiveTonal(scheme),
                    child: const Text('Disconnect'),
                  ),
            primary: !inEditMode
                ? M3EButton.icon(
                    style: .tonal,
                    size: .md,
                    onPressed: () => isEditing.value = true,
                    icon: const Icon(M3EIcons.edit, size: AppIconSize.md),
                    label: Text(hasCredentials ? 'Change Account' : 'Change Token'),
                  )
                : isAccountMode
                ? M3EButton.icon(
                    size: .md,
                    onPressed: isLoading.value ? null : saveAccount,
                    icon: isLoading.value
                        ? M3ELoadingIndicator(size: 24, color: scheme.primary)
                        : const Icon(M3EIcons.check, size: AppIconSize.md),
                    label: const Text('Log In'),
                  )
                : M3EButton.icon(
                    size: .md,
                    onPressed: saveToken,
                    icon: const Icon(M3EIcons.check, size: AppIconSize.md),
                    label: const Text('Save Token'),
                  ),
          ),
        ],
      ),
    );
  }
}

class _ConnectedStatus extends StatelessWidget {
  const new({this.label = 'Connected'});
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

class _InstructionDisclosure extends StatelessWidget {
  const new({required this.title, required this.steps, required this.initiallyExpanded});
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
