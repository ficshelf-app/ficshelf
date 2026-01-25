import 'dart:convert';
import 'dart:math';

import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/components/dashboard/dashboard_section.dart';
import 'package:ficshelf/components/dashboard/dashboard_section_header.dart';
import 'package:ficshelf/components/forms/password_form_field.dart';
import 'package:ficshelf/components/settings/settings_tile.dart';
import 'package:ficshelf/hooks/biometric_setting_hook.dart';
import 'package:ficshelf/hooks/connection_hook.dart';
import 'package:ficshelf/hooks/state_hooks.dart';
import 'package:ficshelf/hooks/repository_hooks.dart';
import 'package:ficshelf/hooks/user_hook.dart';
import 'package:ficshelf/utils/error_service.dart';
import 'package:file_picker/file_picker.dart';
import 'package:file_saver/file_saver.dart';
import 'package:flutter/foundation.dart';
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
    final db = useDb();
    final auth = useAuth();
    final user = useCurrentUser();
    final biometricSetting = useBiometricSetting();
    final syncService = useSyncService();
    final connected = useConnected();

    final ficCount = useFuture(db.getFicCount());

    Future<void> exportData() async {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Exporting data...')));
      try {
        final data = await db.exportFics();
        final String jsonString = jsonEncode(data);

        final String fileName = legalizeFilename(
          'ficshelf_export_${DateTime.now().toIso8601String().split('.').first}',
        );

        final String? path =
            await (kIsWeb ? FileSaver.instance.saveFile : FileSaver.instance.saveAs)(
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
      } catch (e, stackTrace) {
        if (context.mounted) {
          errorReporter.handle(
            e,
            stackTrace,
            context: context,
            message: 'Error exporting data: $e',
          );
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
          final List<Map<String, dynamic>> jsonList = jsonDecode(
            jsonString,
          ).cast<Map<String, dynamic>>();

          await db.importFics(jsonList);

          if (context.mounted) {
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(const SnackBar(content: Text('Data imported successfully!')));

            return true;
          }
        }
      } catch (e, stackTrace) {
        if (context.mounted) {
          errorReporter.handle(
            e,
            stackTrace,
            context: context,
            message: 'Error importing data: $e',
          );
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

    Future<void> showDeletedFics() async {
      final deletedFics = await db.getDeleted(100);

      if (!context.mounted) return;

      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          insetPadding: const .symmetric(horizontal: 16),
          title: Text('Deleted Fics (${deletedFics.length})'),
          content: SizedBox(
            width: min(context.width - 32, 500),
            height: min(400, context.height * 0.6),
            child: deletedFics.isEmpty
                ? const Center(child: Text('No deleted fics found.'))
                : ListView.builder(
                    padding: EdgeInsets.zero,
                    itemCount: deletedFics.length,
                    itemBuilder: (context, index) {
                      final fic = deletedFics[index];
                      return ListTile(
                        title: Text(fic.title, maxLines: 1, overflow: .ellipsis),
                        subtitle: Text('by ${fic.author}', maxLines: 1, overflow: .ellipsis),
                        contentPadding: const .symmetric(vertical: 2),
                        trailing: Row(
                          mainAxisSize: .min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.restore),
                              onPressed: () async {
                                await db.restoreFic(fic.id);
                                triggerRefresh();
                                Navigator.pop(context);
                                showDeletedFics();
                              },
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete_forever),
                              onPressed: () async {
                                final confirmed = await showDialog<bool>(
                                  context: context,
                                  builder: (context) => AlertDialog(
                                    title: const Text('Permanently Delete Fic?'),
                                    content: Text(
                                      'This will permanently delete "${fic.title}" by ${fic.author}. This action cannot be undone.',
                                    ),
                                    actions: [
                                      TextButton(
                                        onPressed: () => Navigator.pop(context),
                                        child: const Text('Cancel'),
                                      ),
                                      FilledButton(
                                        onPressed: () => Navigator.pop(context, true),
                                        style: FilledButton.styleFrom(
                                          backgroundColor: context.error,
                                          foregroundColor: context.onError,
                                        ),
                                        child: const Text('Delete'),
                                      ),
                                    ],
                                  ),
                                );

                                if (confirmed == true) {
                                  if (user?.isOnline == true) {
                                    await syncService.permanentlyDeleteFic(fic.id);
                                  } else {
                                    await db.permanentlyDeleteFic(fic.id);
                                  }
                                  triggerRefresh();
                                  Navigator.pop(context);
                                  showDeletedFics();
                                }
                              },
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
          actions: [
            if (deletedFics.isNotEmpty)
              Row(
                mainAxisSize: .min,
                crossAxisAlignment: .center,
                spacing: 4,
                children: [
                  TextButton.icon(
                    icon: const Icon(Icons.restore),
                    label: const Text('Restore All'),
                    onPressed: () async {
                      await db.restoreAllDeleted();
                      triggerRefresh();
                      if (context.mounted) {
                        Navigator.pop(context);
                        ScaffoldMessenger.of(
                          context,
                        ).showSnackBar(const SnackBar(content: Text('All deleted fics restored')));
                      }
                    },
                  ),
                  FilledButton.icon(
                    icon: const Icon(Icons.delete_forever),
                    onPressed: () async {
                      final confirmed = await showDialog<bool>(
                        context: context,
                        builder: (context) => AlertDialog(
                          title: const Text('Clear All Deleted Fics?'),
                          content: Text(
                            'This will permanently delete ${deletedFics.length} fics. This action cannot be undone.',
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(context),
                              child: const Text('Cancel'),
                            ),
                            FilledButton(
                              onPressed: () => Navigator.pop(context, true),
                              style: FilledButton.styleFrom(
                                backgroundColor: context.error,
                                foregroundColor: context.onError,
                              ),
                              child: const Text('Clear All'),
                            ),
                          ],
                        ),
                      );

                      if (confirmed == true && context.mounted) {
                        if (user?.isOnline == true) {
                          await syncService.permanentlyDeleteAllDeleted();
                        } else {
                          await db.permanentlyDeleteAllDeleted();
                        }
                        triggerRefresh();
                        if (context.mounted) {
                          Navigator.pop(context);
                          ScaffoldMessenger.of(
                            context,
                          ).showSnackBar(const SnackBar(content: Text('All deleted fics cleared')));
                        }
                      }
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: context.error,
                      foregroundColor: context.onError,
                    ),
                    label: const Text('Clear All'),
                  ),
                ],
              ),
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close')),
          ],
          actionsAlignment: deletedFics.isNotEmpty ? .spaceBetween : .end,
        ),
      );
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
                    first: true,
                    leading: const Icon(Icons.info_outline),
                    title: 'About FicShelf',
                    onTap: () => GoRouter.of(context).push('/about'),
                  ),
                  const SizedBox(height: 2),
                  SettingsTile(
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
                  const SizedBox(height: 2),
                  SettingsTile(
                    leading: const Icon(Icons.upload),
                    title: 'Import Data',
                    subtitle: 'Import data from a JSON file',
                    onTap: () async {
                      if (await importData()) {
                        triggerRefresh();
                      }
                    },
                  ),
                  const SizedBox(height: 2),
                  SettingsTile(
                    leading: const Icon(Icons.download),
                    title: 'Export Data',
                    subtitle: 'Export data to a JSON file',
                    onTap: () => exportData(),
                  ),
                  const SizedBox(height: 2),
                  SettingsTile(
                    last: true,
                    leading: const Icon(Icons.restore_from_trash_outlined),
                    title: 'Deleted Fics',
                    subtitle: 'View and permanently clear deleted fics',
                    onTap: () async {
                      showDeletedFics();
                    },
                  ),
                ],
              ),
            ),

            if (user?.isOnline == true)
              DashboardSection(
                header: const DashboardSectionHeader(
                  title: "Account",
                  subtitle: "Profile details and data management",
                ),
                child: Column(
                  children: [
                    SettingsTile(
                      first: true,
                      leading: const Icon(Icons.email),
                      title: 'Email',
                      subtitle: user?.email ?? 'N/A',
                    ),
                    const SizedBox(height: 2),
                    SettingsTile(
                      leading: const Icon(Icons.calendar_today),
                      title: 'Registered On',
                      subtitle: user?.createdAt != null
                          ? DateFormat.yMMMd().format(user!.createdAt)
                          : 'N/A',
                    ),
                    const SizedBox(height: 2),
                    SettingsTile(
                      leading: const Icon(Icons.numbers),
                      title: 'Total Fic Count',
                      subtitle: ficCount.hasData ? ficCount.data.toString() : "...",
                    ),
                    const SizedBox(height: 2),
                    SettingsTile(
                      leading: const Icon(Icons.cloud_sync),
                      title: 'Sync with Cloud',
                      subtitle: syncService.lastSyncAt.value != null
                          ? 'Last sync: ${DateFormat.yMMMd().add_jm().format(syncService.lastSyncAt.value!)}'
                          : 'Never synced',
                      trailing: syncService.isSyncing.value
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : null,
                      disabled: !connected.value,
                      onTap: () async {
                        if (syncService.isSyncing.value) return;

                        try {
                          final result = await syncService.sync();

                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: result > 0
                                    ? Text('Successfully synced $result items')
                                    : const Text('Nothing to sync'),
                              ),
                            );
                          }
                        } catch (e, stackTrace) {
                          if (context.mounted) {
                            errorReporter.handle(e, stackTrace);
                          }
                        }
                      },
                    ),
                    const SizedBox(height: 2),
                    SettingsTile(
                      leading: const Icon(Icons.lock_outline),
                      title: 'Change Password',
                      disabled: !connected.value,
                      onTap: () async {
                        updatePassword();
                      },
                    ),
                    const SizedBox(height: 2),
                    SettingsTile(
                      last: true,
                      leading: Icon(Icons.delete_forever, color: context.error),
                      title: 'Delete Account',
                      disabled: !connected.value,
                      onTap: () async {
                        deleteAccount();
                      },
                    ),
                  ],
                ),
              ),

            ElevatedButton(
              onPressed: () async {
                context.go('/logout');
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
