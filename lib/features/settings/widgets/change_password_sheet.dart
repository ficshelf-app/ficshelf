import 'package:ficshelf/core/utils/app_notifications.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/utils/error_reporter.dart';
import 'package:ficshelf/core/widgets/busy_icon.dart';
import 'package:ficshelf/core/widgets/discard_guard.dart';
import 'package:ficshelf/core/widgets/m3e_surfaces.dart';
import 'package:ficshelf/core/widgets/sheet_chrome.dart';
import 'package:ficshelf/injector.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class ChangePasswordSheet extends HookWidget {
  const new({required this.onSave, super.key});

  final Future<void> Function(String password) onSave;

  static Future<void> show(
    BuildContext context, {
    required Future<void> Function(String password) onSave,
  }) => showM3EModalBottomSheet<void>(
    context: context,
    enableDrag: false,
    builder: (_) => ChangePasswordSheet(onSave: onSave),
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
        await onSave(newPassword.text);
        if (context.mounted) {
          Navigator.pop(context);
          AppNotifications.showSuccess(context, 'Password updated');
        }
      } catch (e, st) {
        getIt<ErrorReporter>().handle(e, st, context: context.mounted ? context : null);
      } finally {
        if (context.mounted) saving.value = false;
      }
    }

    return DiscardGuard(
      isDirty: !saving.value && (newPassword.text.isNotEmpty || confirmPassword.text.isNotEmpty),
      child: SheetScaffold(
        title: 'Update password',
        primary: M3EButton.icon(
          size: .md,
          onPressed: saving.value ? null : save,
          icon: BusyIcon(
            busy: saving.value,
            color: scheme.primary,
            icon: const Icon(M3EIcons.check, size: AppIconSize.md),
          ),
          label: const Text('Update password'),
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
                    label: 'New password',
                    obscureText: true,
                    showPasswordToggle: true,
                    leading: const Icon(M3EIcons.lock_outline, size: AppIconSize.md),
                    validator: (val) => (val?.length ?? 0) < 6 ? 'Minimum 6 characters' : null,
                  ),
                  M3ETextFormField(
                    controller: confirmPassword,
                    label: 'Confirm password',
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
