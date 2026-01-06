import 'dart:convert';
import 'dart:math';

import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/components/dashboard/dashboard_section.dart';
import 'package:ficshelf/components/dashboard/dashboard_section_header.dart';
import 'package:ficshelf/components/forms/password_form_field.dart';
import 'package:ficshelf/components/settings/settings_tile.dart';
import 'package:ficshelf/hooks/biometric_setting_hook.dart';
import 'package:ficshelf/hooks/refresh_trigger_hook.dart';
import 'package:ficshelf/hooks/repository_hooks.dart';
import 'package:ficshelf/hooks/theme_mode_hook.dart';
import 'package:file_picker/file_picker.dart';
import 'package:file_saver/file_saver.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:legalize/legalize.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SettingsScreen extends HookWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final repository = useFicRepository();
    final auth = useAuth();
    final user = useCurrentUser();
    final refreshTrigger = useRefreshTrigger();
    final brightness = useThemeMode();
    final biometricSetting = useBiometricSetting();

    final ficCount = useFuture(repository.getFicCount(user!.id));

    Future<void> exportData() async {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Exporting data...')));
      try {
        final data = await repository.exportUserData(user.id);
        final String jsonString = jsonEncode(data);

        final String fileName = legalizeFilename(
          'ficshelf_export_${DateTime.now().toIso8601String().split('.').first}',
        );

        final String? path = await FileSaver.instance.saveAs(
          name: fileName,
          bytes: utf8.encode(jsonString),
          fileExtension: 'json',
          mimeType: .json,
        );

        if (context.mounted) {
          if (path != null && path.isNotEmpty) {
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text('Data exported to $path')));
          } else {
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(const SnackBar(content: Text('Export cancelled.')));
          }
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('Error exporting data: $e')));
        }
      }
    }

    Future<bool> importData() async {
      try {
        FilePickerResult? result = await FilePicker.platform.pickFiles(
          type: .custom,
          allowedExtensions: ['json'],
        );

        if (result != null && result.files.single.bytes != null) {
          if (context.mounted) {
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(const SnackBar(content: Text('Importing data...')));
          }

          final String jsonString = utf8.decode(result.files.single.bytes!);
          final List<dynamic> jsonList = jsonDecode(jsonString);

          await repository.importUserData([
            for (final item in jsonList)
              {
                'user': user.id,
                'title': item['title'],
                'author': item['author'],
                'words': item['words'],
                'source': item['source'].startsWith("NOLINK") ? null : item['source'],
                'description': item['description'],
                'chapters': item['chapters'],
                'status': item['status'] ?? "complete",
                'read_status': item['read_status'] ?? "unread",
                'created_at': item['created_at']?.convert(DateTime.parse)?.toIso8601String(),
                'updated_at': item['updated_at']?.convert(DateTime.parse)?.toIso8601String(),
                'added_at': DateTime.parse(item['added_at']).toIso8601String(),
                'finished_at': item['finished_at']?.convert(DateTime.parse)?.toIso8601String(),
                'tags': item['tags'],
              },
          ]);

          if (context.mounted) {
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(const SnackBar(content: Text('Data imported successfully!')));

            return true;
          }
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('Error importing data: $e')));
        }
      }

      return false;
    }

    Future<void> updatePassword() async {
      final controller = TextEditingController();
      final confirmController = TextEditingController();
      final formKey = GlobalKey<FormState>();

      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => HookBuilder(
          builder: (context) {
            final isConfirmVisible = useState(false);

            return AlertDialog(
              insetPadding: const .symmetric(horizontal: 16),
              title: const Text('Update Password'),
              content: SizedBox(
                width: min(context.width - 32, 400),
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: .min,
                    children: [
                      PasswordFormField(
                        controller: controller,
                        labelText: 'New Password',
                        validator: (val) => (val?.length ?? 0) < 6 ? 'Minimum 6 characters' : null,
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: confirmController,
                        obscureText: !isConfirmVisible.value,
                        decoration: InputDecoration(
                          labelText: 'Confirm Password',
                          prefixIcon: const Icon(Icons.lock_outline),
                          suffixIcon: IconButton(
                            icon: Icon(
                              isConfirmVisible.value
                                  ? Icons.visibility_off_outlined
                                  : Icons.visibility_outlined,
                            ),
                            onPressed: () => isConfirmVisible.value = !isConfirmVisible.value,
                          ),
                        ),
                        validator: (val) {
                          if (val != controller.text) return 'Passwords do not match';
                          return null;
                        },
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
                FilledButton(
                  onPressed: () {
                    if (formKey.currentState!.validate()) {
                      Navigator.pop(context, true);
                    }
                  },
                  child: const Text('Update'),
                ),
              ],
            );
          },
        ),
      );

      if (confirmed == true && context.mounted) {
        try {
          await auth.updateUser(UserAttributes(password: controller.text));
          if (context.mounted) {
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(const SnackBar(content: Text('Password updated successfully!')));
          }
        } catch (e) {
          if (context.mounted) {
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text('Error updating password: $e')));
          }
        }
      }
    }

    Future<void> deleteAccount() async {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          insetPadding: const .symmetric(horizontal: 16),
          title: const Text('Delete Account?'),
          content: SizedBox(
            width: min(context.width - 32, 400),
            child: const Text(
              'This action is irreversible and will delete all your fic data. Are you absolutely sure?',
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              style: FilledButton.styleFrom(
                backgroundColor: context.error,
                foregroundColor: context.onError,
              ),
              child: const Text('Delete Everything'),
            ),
          ],
        ),
      );

      if (confirmed == true && context.mounted) {
        try {
          await Supabase.instance.client.rpc('delete_user');
          await auth.signOut();
          if (context.mounted) {
            context.go('/login');
          }
        } catch (e) {
          if (context.mounted) {
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text('Error deleting account: $e')));
          }
        }
      }
    }

    return Scaffold(
      appBar: AppBar(automaticallyImplyLeading: false, title: const Text('Settings')),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: .stretch,
          children: [
            DashboardSection(
              header: const DashboardSectionHeader(
                title: "General",
                subtitle: "App appearance and information",
              ),
              child: Column(
                children: [
                  SettingsTile(
                    index: 0,
                    total: 3,
                    leading: const Icon(Icons.info_outline),
                    title: 'About FicShelf',
                    onTap: () => GoRouter.of(context).push('/about'),
                  ),
                  const SizedBox(height: 2),
                  SettingsTile(
                    index: 1,
                    total: 3,
                    leading: Icon(switch (brightness.value) {
                      .light => Icons.wb_sunny,
                      .dark => Icons.nightlight_round,
                      .system => Icons.brightness_auto,
                    }),
                    title: 'App Theme',
                    subtitle: 'Light, Dark, or System Default',
                    onTap: () {
                      brightness.value = switch (brightness.value) {
                        .light => .dark,
                        .dark => .light,
                        .system => .system,
                      };
                    },
                  ),
                  const SizedBox(height: 2),
                  SettingsTile(
                    index: 2,
                    total: 3,
                    leading: const Icon(Icons.fingerprint),
                    title: 'Fingerprint Lock',
                    subtitle: 'Lock the app on startup',
                    trailing: Switch(
                      value: biometricSetting.isEnabled,
                      onChanged: biometricSetting.isAvailable ? biometricSetting.setEnabled : null,
                    ),
                    onTap: biometricSetting.isAvailable
                        ? () => biometricSetting.setEnabled(!biometricSetting.isEnabled)
                        : null,
                  ),
                ],
              ),
            ),

            DashboardSection(
              header: const DashboardSectionHeader(
                title: "Account",
                subtitle: "Profile details and data management",
              ),
              child: Column(
                children: [
                  SettingsTile(
                    index: 0,
                    total: 3,
                    leading: const Icon(Icons.email),
                    title: 'Email',
                    subtitle: user.email ?? 'N/A',
                  ),
                  const SizedBox(height: 2),
                  SettingsTile(
                    index: 1,
                    total: 3,
                    leading: const Icon(Icons.calendar_today),
                    title: 'Registered On',
                    subtitle: DateFormat.yMMMd().format(.parse(user.createdAt)),
                  ),
                  const SizedBox(height: 2),
                  SettingsTile(
                    index: 2,
                    total: 3,
                    leading: const Icon(Icons.numbers),
                    title: 'Total Fic Count',
                    subtitle: ficCount.hasData ? ficCount.data.toString() : "...",
                  ),
                ],
              ),
            ),

            DashboardSection(
              header: const DashboardSectionHeader(
                title: "Security & Data",
                subtitle: "Manage your credentials and account data",
              ),
              child: Column(
                children: [
                  SettingsTile(
                    index: 0,
                    total: 4,
                    leading: const Icon(Icons.upload),
                    title: 'Import Data',
                    subtitle: 'Import data from a JSON file',
                    onTap: () async {
                      if (await importData()) {
                        refreshTrigger.value++;
                      }
                    },
                  ),
                  const SizedBox(height: 2),
                  SettingsTile(
                    index: 1,
                    total: 4,
                    leading: const Icon(Icons.download),
                    title: 'Export Data',
                    subtitle: 'Export data to a JSON file',
                    onTap: () => exportData(),
                  ),
                  const SizedBox(height: 2),
                  SettingsTile(
                    index: 2,
                    total: 4,
                    leading: const Icon(Icons.lock_outline),
                    title: 'Change Password',
                    onTap: () async {
                      updatePassword();
                    },
                  ),
                  const SizedBox(height: 2),
                  SettingsTile(
                    index: 3,
                    total: 4,
                    leading: Icon(Icons.delete_forever, color: context.error),
                    title: 'Delete Account',
                    onTap: () async {
                      deleteAccount();
                    },
                  ),
                ],
              ),
            ),

            ElevatedButton(
              onPressed: () async {
                try {
                  await auth.signOut();
                  if (context.mounted) {
                    context.replace('/login');
                  }
                } catch (e) {
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(
                    context,
                  ).showSnackBar(SnackBar(content: Text('Error logging out: $e')));
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: context.error,
                foregroundColor: context.onError,
                padding: const .symmetric(vertical: 15.0),
                shape: RoundedRectangleBorder(borderRadius: .circular(12.0)),
              ),
              child: Text('Log Out', style: context.titleMedium?.copyWith(color: context.onError)),
            ).paddingSymmetric(horizontal: 8, vertical: 12),
          ],
        ),
      ),
    );
  }
}
