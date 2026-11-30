import 'package:ficshelf/core/utils/app_haptics.dart';
import 'package:ficshelf/core/utils/app_notifications.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/utils/error_reporter.dart';
import 'package:ficshelf/core/utils/settings.dart';
import 'package:ficshelf/core/widgets/busy_icon.dart';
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

class _Ao3SessionSettingsSheet extends HookWidget {
  const new({required this.settings, this.metadataService});
  final Settings settings;
  final MetadataService? metadataService;

  @override
  Widget build(BuildContext context) {
    final usernameController = useTextEditingController(text: settings.ao3Username.value ?? '');
    final passwordController = useTextEditingController();
    final formKey = useMemoized(GlobalKey<FormState>.new);
    final isEditing = useState<bool>(false);
    final isLoading = useState<bool>(false);

    final theme = M3ETheme.of(context);
    final scheme = theme.colorScheme;
    final typeScale = theme.typeScale;

    useListenable(Listenable.merge([usernameController, passwordController]));
    final isConfigured = settings.hasAo3SessionToken.value;
    final inEditMode = !isConfigured || isEditing.value;
    final hasCredentials = settings.hasAo3Credentials.value;

    Future<void> saveAccount() async {
      if (!formKey.currentState!.validate()) {
        AppHaptics.error();
        return;
      }
      final username = usernameController.text.trim();
      final password = passwordController.text;

      isLoading.value = true;
      try {
        final session = await (metadataService ?? getIt<MetadataService>()).loginAo3(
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
                ? 'Connected to AO3 as @${session.username}'
                : 'Connected to AO3',
          );
        }
      } catch (e, st) {
        getIt<ErrorReporter>().handle(e, st, context: context.mounted ? context : null);
        if (context.mounted) AppHaptics.error();
      } finally {
        if (context.mounted) isLoading.value = false;
      }
    }

    final connectedMessage = hasCredentials && settings.ao3Username.value != null
        ? 'Connected as @${settings.ao3Username.value}. Restricted works are available and your session renews automatically.'
        : 'Restricted works access on AO3 is active on this device.';

    return IntegrationSheet(
      title: 'AO3 session',
      isDirty:
          inEditMode &&
          (passwordController.text.isNotEmpty ||
              usernameController.text != (settings.ao3Username.value ?? '')),
      inEditMode: inEditMode,
      isConfigured: isConfigured,
      connectedStatus: ConnectedStatus(label: hasCredentials ? 'Auto-renew active' : 'Connected'),
      onBack: () => isEditing.value = false,
      onDisconnect: () => confirmDisconnect(
        context,
        service: 'AO3',
        body: 'Your AO3 session will be removed from this device. You can sign in again later.',
        clear: settings.clearAo3Session,
        clearedMessage: 'AO3 session cleared',
      ),
      primary: !inEditMode
          ? M3EButton.icon(
              style: .tonal,
              size: .md,
              onPressed: () => isEditing.value = true,
              icon: const Icon(M3EIcons.edit, size: AppIconSize.md),
              label: const Text('Change account'),
            )
          : M3EButton.icon(
              size: .md,
              onPressed: isLoading.value ? null : saveAccount,
              icon: BusyIcon(
                busy: isLoading.value,
                color: scheme.primary,
                icon: const Icon(M3EIcons.check, size: AppIconSize.md),
              ),
              label: const Text('Log in'),
            ),
      body: !inEditMode
          ? Text(
              connectedMessage,
              style: typeScale.bodyMedium.copyWith(color: scheme.onSurfaceVariant),
            )
          : Form(
              key: formKey,
              child: AutofillGroup(
                child: Column(
                  crossAxisAlignment: .stretch,
                  spacing: AppSpacing.md,
                  children: [
                    Text(
                      'Log in with your AO3 account to access restricted works.',
                      style: typeScale.bodyMedium.copyWith(color: scheme.onSurfaceVariant),
                    ),
                    M3ETextFormField(
                      controller: usernameController,
                      label: 'Username or email',
                      leading: const Icon(M3EIcons.person),
                      autofillHints: const [AutofillHints.username],
                      validator: (value) => (value?.trim().isEmpty ?? true)
                          ? 'Enter your AO3 username or email'
                          : null,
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
                          (value?.isEmpty ?? true) ? 'Enter your AO3 password' : null,
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
