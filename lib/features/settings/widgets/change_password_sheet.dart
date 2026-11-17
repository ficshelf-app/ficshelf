import 'package:ficshelf/core/utils/app_notifications.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/utils/user_message.dart';
import 'package:ficshelf/core/widgets/discard_guard.dart';
import 'package:ficshelf/core/widgets/m3e_surfaces.dart';
import 'package:ficshelf/core/widgets/sheet_chrome.dart';
import 'package:ficshelf/injector.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show UserAttributes;

class ChangePasswordSheet extends HookWidget {
  const new({super.key});

  static Future<void> show(BuildContext context) => showM3EModalBottomSheet<void>(
    context: context,
    enableDrag: false,
    builder: (_) => const ChangePasswordSheet(),
  );

  @override
  Widget build(BuildContext context) {
    final newPassword = useTextEditingController();
    final confirmPassword = useTextEditingController();
    final formKey = useMemoized(GlobalKey<FormState>.new);
    final saving = useState(false);
    final scheme = M3ETheme.of(context).colorScheme;

    useListenable(Listenable.merge([newPassword, confirmPassword]));

    Future<void> save() async {
      if (!formKey.currentState!.validate()) return;
      saving.value = true;
      try {
        await getIt<Auth>().updateUser(UserAttributes(password: newPassword.text));
        if (context.mounted) {
          Navigator.pop(context);
          AppNotifications.showSuccess(context, 'Password updated successfully!');
        }
      } catch (e) {
        if (context.mounted) AppNotifications.showError(context, userMessage(e));
      } finally {
        if (context.mounted) saving.value = false;
      }
    }

    return DiscardGuard(
      isDirty: !saving.value && (newPassword.text.isNotEmpty || confirmPassword.text.isNotEmpty),
      child: SheetScaffold(
        title: 'Update Password',
        primary: M3EButton.icon(
          size: .md,
          onPressed: saving.value ? null : save,
          icon: saving.value
              ? M3ELoadingIndicator(size: 24, color: scheme.primary)
              : const Icon(M3EIcons.check, size: AppIconSize.md),
          label: const Text('Update Password'),
        ),
        children: [
          Padding(
            padding: const .symmetric(horizontal: AppSpacing.lg),
            child: Form(
              key: formKey,
              child: Column(
                crossAxisAlignment: .stretch,
                spacing: AppSpacing.md,
                children: [
                  Text(
                    "Enter your new password below. Make sure it's at least 6 characters long.",
                    style: M3ETheme.of(context).typeScale.bodyMedium,
                  ),
                  M3ETextFormField(
                    controller: newPassword,
                    label: 'New Password',
                    obscureText: true,
                    showPasswordToggle: true,
                    leading: const Icon(M3EIcons.lock_outline, size: AppIconSize.md),
                    validator: (val) => (val?.length ?? 0) < 6 ? 'Minimum 6 characters' : null,
                  ),
                  M3ETextFormField(
                    controller: confirmPassword,
                    label: 'Confirm Password',
                    obscureText: true,
                    showPasswordToggle: true,
                    leading: const Icon(M3EIcons.lock_outline, size: AppIconSize.md),
                    validator: (val) => val != newPassword.text ? 'Passwords do not match' : null,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
