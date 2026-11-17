import 'package:ficshelf/core/utils/app_haptics.dart';
import 'package:ficshelf/core/utils/app_notifications.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/utils/settings.dart';
import 'package:ficshelf/core/utils/user_message.dart';
import 'package:ficshelf/core/widgets/m3e_surfaces.dart';
import 'package:ficshelf/features/settings/widgets/integration_sheet.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/services/metadata_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

Future<void> showAo3SessionSettingsSheet(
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
        AppHaptics.error();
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
            AppHaptics.confirm();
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
            AppHaptics.confirm();
            Navigator.pop(context);
            AppNotifications.showSuccess(context, 'AO3 credentials saved.');
          }
        }
      } catch (e) {
        if (context.mounted) {
          AppHaptics.error();
          AppNotifications.showError(context, userMessage(e));
        }
      } finally {
        isLoading.value = false;
      }
    }

    Future<void> saveToken() async {
      if (!tokenFormKey.currentState!.validate()) {
        AppHaptics.error();
        return;
      }
      AppHaptics.confirm();
      await settings.saveAo3Session(tokenController.text);
      await settings.clearAo3Credentials();
      if (context.mounted) {
        Navigator.pop(context);
        AppNotifications.showSuccess(context, 'AO3 session token saved.');
      }
    }

    final isAccountMode = authMode.value == _Ao3AuthMode.account;
    final connectedMessage = hasCredentials && settings.ao3Username.value != null
        ? 'Connected as @${settings.ao3Username.value}. Restricted works are available and your session renews automatically.'
        : 'Restricted works access on AO3 is active on this device.';

    return IntegrationSheet(
      title: 'AO3 Session',
      isDirty:
          inEditMode &&
          (passwordController.text.isNotEmpty ||
              tokenController.text.isNotEmpty ||
              usernameController.text != (settings.ao3Username.value ?? '')),
      inEditMode: inEditMode,
      isConfigured: isConfigured,
      connectedStatus: ConnectedStatus(label: hasCredentials ? 'Auto-Renew Active' : 'Connected'),
      onBack: () => isEditing.value = false,
      onDisconnect: () => confirmDisconnect(
        context,
        service: 'AO3',
        body: 'Your AO3 session will be removed from this device. You can sign in again later.',
        clear: settings.clearAo3Session,
        clearedMessage: 'AO3 session cleared.',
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
      body: !inEditMode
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
                            validator: (value) =>
                                (value?.trim().isEmpty ?? true) ? 'Enter your AO3 username' : null,
                          ),
                          M3ETextFormField(
                            controller: passwordController,
                            label: 'Password',
                            obscureText: true,
                            showPasswordToggle: true,
                            supportingText: keychainNote,
                            leading: const Icon(M3EIcons.lock),
                            autofillHints: const [AutofillHints.password],
                            validator: (value) =>
                                (value?.trim().isEmpty ?? true) ? 'Enter your AO3 password' : null,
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
                        InstructionDisclosure(
                          title: 'Where do I find my token?',
                          steps: _instructions,
                          initiallyExpanded: !isConfigured,
                        ),
                        SecretField(
                          controller: tokenController,
                          label: isConfigured ? 'New Session Token' : 'Session Token',
                          emptyError: 'Enter an AO3 session token',
                        ),
                      ],
                    ),
                  ),
              ],
            ),
    );
  }
}
