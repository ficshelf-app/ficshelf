import 'dart:async';

import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficfetch/ficfetch.dart';
import 'package:ficshelf/core/utils/app_notifications.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/utils/settings.dart';
import 'package:ficshelf/core/widgets/m3e_surfaces.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/services/metadata_service.dart';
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

Future<void> showAo3SessionSettingsDialog(
  BuildContext context,
  Settings settings, {
  MetadataService? metadataService,
}) async {
  await showM3EModalBottomSheet<void>(
    context: context,
    builder: (context) =>
        _Ao3SessionSettingsSheet(settings: settings, metadataService: metadataService),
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

    Future<void> clear() async {
      unawaited(HapticFeedback.selectionClick());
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
                if (!inEditMode) const _ConnectedStatusBadge(),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            if (!inEditMode) ...[
              Text(
                'EPUB uploads to BookFusion are active on this device.',
                style: typeScale.bodyMedium.copyWith(color: scheme.onSurfaceVariant),
              ),
              const SizedBox(height: AppSpacing.md),
              const _SecurityNotice(),
            ] else ...[
              if (!isConfigured)
                Text(
                  'Enter your BookFusion API key to upload EPUBs.',
                  style: typeScale.bodyMedium.copyWith(color: scheme.onSurfaceVariant),
                )
              else
                Text(
                  'Enter a new API Key to replace the currently saved one.',
                  style: typeScale.bodyMedium.copyWith(color: scheme.onSurfaceVariant),
                ),
              const SizedBox(height: AppSpacing.md),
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
                    const _SecurityNotice(),
                  ],
                ),
              ),
            ],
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

    Future<void> clear() async {
      unawaited(HapticFeedback.selectionClick());
      await settings.clearAo3Session();
      if (context.mounted) {
        Navigator.pop(context);
        AppNotifications.showInfo(context, 'AO3 session cleared.');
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
                if (!inEditMode)
                  _ConnectedStatusBadge(label: hasCredentials ? 'Auto-Renew Active' : 'Connected'),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            if (!inEditMode) ...[
              if (hasCredentials && settings.ao3Username.value != null)
                Text(
                  'Connected as @${settings.ao3Username.value}.\nRestricted works access on AO3 is active with automatic session renewal.',
                  style: typeScale.bodyMedium.copyWith(color: scheme.onSurfaceVariant),
                )
              else
                Text(
                  'Restricted works access on AO3 is active on this device.',
                  style: typeScale.bodyMedium.copyWith(color: scheme.onSurfaceVariant),
                ),
              const SizedBox(height: AppSpacing.md),
              const _SecurityNotice(),
            ] else ...[
              Container(
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHighest.alphaPercent(50),
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                padding: const .all(AppSpacing.xxs),
                child: Row(
                  children: [
                    Expanded(
                      child: M3EButton(
                        style: authMode.value == _Ao3AuthMode.account
                            ? M3EButtonStyle.filled
                            : M3EButtonStyle.text,
                        onPressed: () {
                          authMode.value = _Ao3AuthMode.account;
                        },
                        child: const Text('AO3 Account'),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: M3EButton(
                        style: authMode.value == _Ao3AuthMode.token
                            ? M3EButtonStyle.filled
                            : M3EButtonStyle.text,
                        onPressed: () {
                          authMode.value = _Ao3AuthMode.token;
                        },
                        child: const Text('Session Token'),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              if (authMode.value == _Ao3AuthMode.account) ...[
                Text(
                  'Log in with your AO3 credentials to automatically fetch restricted works and renew expired sessions.',
                  style: typeScale.bodyMedium.copyWith(color: scheme.onSurfaceVariant),
                ),
                const SizedBox(height: AppSpacing.md),
                Form(
                  key: accountFormKey,
                  child: AutofillGroup(
                    child: Column(
                      mainAxisSize: .min,
                      crossAxisAlignment: .stretch,
                      children: [
                        M3ETextFormField(
                          controller: usernameController,
                          label: 'Username or Email',
                          placeholder: 'Your AO3 username or email...',
                          leading: const Icon(M3EIcons.person),
                          autofillHints: const [AutofillHints.username],
                          validator: (value) =>
                              (value?.trim().isEmpty ?? true) ? 'Enter your AO3 username' : null,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        M3ETextFormField(
                          controller: passwordController,
                          label: 'Password',
                          obscureText: true,
                          showPasswordToggle: true,
                          placeholder: 'Your AO3 password...',
                          leading: const Icon(M3EIcons.lock),
                          autofillHints: const [AutofillHints.password],
                          validator: (value) =>
                              (value?.trim().isEmpty ?? true) ? 'Enter your AO3 password' : null,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        const _SecurityNotice(),
                      ],
                    ),
                  ),
                ),
              ] else ...[
                if (!isConfigured)
                  Text(
                    'Enter your AO3 session token to fetch restricted works.',
                    style: typeScale.bodyMedium.copyWith(color: scheme.onSurfaceVariant),
                  )
                else
                  Text(
                    'Enter a new Session Token to replace the currently saved one.',
                    style: typeScale.bodyMedium.copyWith(color: scheme.onSurfaceVariant),
                  ),
                const SizedBox(height: AppSpacing.md),
                Form(
                  key: tokenFormKey,
                  child: Column(
                    mainAxisSize: .min,
                    crossAxisAlignment: .stretch,
                    children: [
                      const _InstructionSteps(steps: _instructions),
                      const SizedBox(height: AppSpacing.md),
                      M3ETextFormField(
                        controller: tokenController,
                        label: isConfigured ? 'New Session Token' : 'Session Token',
                        obscureText: true,
                        showPasswordToggle: true,
                        placeholder: 'Paste _otwarchive_session value...',
                        leading: const Icon(M3EIcons.vpn_key),
                        trailing: M3EIconButton(
                          icon: const Icon(M3EIcons.content_paste, size: 20),
                          tooltip: 'Paste from clipboard',
                          onPressed: () => _pasteFromClipboard(tokenController),
                          variant: .standard,
                        ),
                        validator: (value) =>
                            (value?.trim().isEmpty ?? true) ? 'Enter an AO3 session token' : null,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      const _SecurityNotice(),
                    ],
                  ),
                ),
              ],
            ],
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
                    label: Text(hasCredentials ? 'Change Account' : 'Change Token'),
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
                  if (authMode.value == _Ao3AuthMode.account)
                    M3EButton.icon(
                      onPressed: isLoading.value ? null : saveAccount,
                      icon: const Icon(M3EIcons.check),
                      label: Text(isLoading.value ? 'Logging in...' : 'Log In'),
                    )
                  else
                    M3EButton.icon(
                      onPressed: saveToken,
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
  const new({required this.steps});
  final List<String> steps;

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

class _ConnectedStatusBadge extends StatelessWidget {
  const new({this.label = 'Connected'});
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = M3ETheme.of(context);
    final scheme = theme.colorScheme;
    final typeScale = theme.typeScale;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xs),
      decoration: BoxDecoration(
        color: scheme.success.alphaPercent(12),
        borderRadius: BorderRadius.circular(AppRadius.round),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(M3EIcons.check_circle, size: 14, color: scheme.success),
          const SizedBox(width: AppSpacing.xs),
          Text(
            label,
            style: typeScale.labelSmall.copyWith(
              color: scheme.success,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _SecurityNotice extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final theme = M3ETheme.of(context);
    final scheme = theme.colorScheme;
    final typeScale = theme.typeScale;

    return Row(
      children: [
        Icon(M3EIcons.lock, size: 14, color: scheme.onSurfaceVariant.alphaPercent(70)),
        const SizedBox(width: AppSpacing.xs),
        Expanded(
          child: Text(
            'Stored securely in your device keychain',
            style: typeScale.labelSmall.copyWith(color: scheme.onSurfaceVariant.alphaPercent(70)),
          ),
        ),
      ],
    );
  }
}
