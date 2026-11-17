import 'package:ficfetch/ficfetch.dart';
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

Future<void> showFfnSessionSettingsSheet(
  BuildContext context,
  Settings settings, {
  MetadataService? metadataService,
}) async {
  await showM3EModalBottomSheet<void>(
    context: context,
    enableDrag: false,
    builder: (context) =>
        _FfnSessionSettingsSheet(settings: settings, metadataService: metadataService),
  );
}

class _FfnSessionSettingsSheet extends HookWidget {
  const new({required this.settings, this.metadataService});
  final Settings settings;
  final MetadataService? metadataService;

  @override
  Widget build(BuildContext context) {
    final emailController = useTextEditingController();
    final passwordController = useTextEditingController();
    final formKey = useMemoized(GlobalKey<FormState>.new);
    final isEditing = useState<bool>(false);
    final isLoading = useState<bool>(false);

    final theme = M3ETheme.of(context);
    final scheme = theme.colorScheme;
    final typeScale = theme.typeScale;

    useListenable(Listenable.merge([emailController, passwordController]));
    final isConfigured = settings.hasFfnSession.value;
    final inEditMode = !isConfigured || isEditing.value;
    final account = settings.ffnAccount.value;

    Future<void> logIn() async {
      if (!formKey.currentState!.validate()) {
        AppHaptics.error();
        return;
      }
      void fail(String message) {
        if (!context.mounted) return;
        AppHaptics.error();
        AppNotifications.showError(context, message);
      }

      isLoading.value = true;
      try {
        final email = emailController.text.trim();
        await (metadataService ?? getIt<MetadataService>()).loginFfn(
          email: email,
          password: passwordController.text,
        );
        if (context.mounted) {
          TextInput.finishAutofillContext();
          AppHaptics.confirm();
          Navigator.pop(context);
          AppNotifications.showSuccess(context, 'Connected to FanFiction.net as $email.');
        }
      } catch (e) {
        fail(userMessage(e));
      } finally {
        if (context.mounted) isLoading.value = false;
      }
    }

    return IntegrationSheet(
      title: 'FanFiction.net',
      isDirty:
          inEditMode && (emailController.text.isNotEmpty || passwordController.text.isNotEmpty),
      inEditMode: inEditMode,
      isConfigured: isConfigured,
      connectedStatus: const ConnectedStatus(),
      onBack: () => isEditing.value = false,
      onDisconnect: () => confirmDisconnect(
        context,
        service: 'FanFiction.net',
        body: 'Your FanFiction.net login will be removed from this device. You can sign in again later.',
        clear: settings.clearFfn,
        clearedMessage: 'FanFiction.net login cleared.',
      ),
      primary: !inEditMode
          ? M3EButton.icon(
              style: .tonal,
              size: .md,
              onPressed: () => isEditing.value = true,
              icon: const Icon(M3EIcons.edit, size: AppIconSize.md),
              label: const Text('Change Account'),
            )
          : M3EButton.icon(
              size: .md,
              onPressed: isLoading.value ? null : logIn,
              icon: isLoading.value
                  ? M3ELoadingIndicator(size: 24, color: scheme.primary)
                  : const Icon(M3EIcons.check, size: AppIconSize.md),
              label: const Text('Log In'),
            ),
      body: !inEditMode
          ? Text(
              account != null
                  ? 'Connected as $account. Stories download through the official app connection and your session renews automatically.'
                  : 'Stories download through the official app connection and your session renews automatically.',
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
                      'Log in to download stories longer than $ffnScrapeChapterLimit chapters. '
                      'Signed up with Google or Apple? Set a password in your FanFiction.net account settings first.',
                      style: typeScale.bodyMedium.copyWith(color: scheme.onSurfaceVariant),
                    ),
                    M3ETextFormField(
                      controller: emailController,
                      label: 'Email',
                      leading: const Icon(M3EIcons.person),
                      autofillHints: const [AutofillHints.email],
                      validator: (value) => (value?.trim().isEmpty ?? true)
                          ? 'Enter your FanFiction.net email'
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
                      validator: (value) => (value?.trim().isEmpty ?? true)
                          ? 'Enter your FanFiction.net password'
                          : null,
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
