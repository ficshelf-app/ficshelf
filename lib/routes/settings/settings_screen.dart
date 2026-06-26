import 'package:auto_route/auto_route.dart';
import 'dart:convert';

import 'package:ficshelf/utils/app_notifications.dart';
import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/components/custom/custom_dialog.dart';
import 'package:ficshelf/components/app_section.dart';
import 'package:ficshelf/components/app_section_header.dart';
import 'package:ficshelf/components/fields/password_form_field.dart';
import 'package:ficshelf/database/database.dart';
import 'package:ficshelf/routes/settings/components/integration_settings_dialogs.dart';
import 'package:ficshelf/routes/settings/components/settings_tile.dart';
import 'package:ficshelf/routes/settings/components/settings_word_cloud.dart';
import 'package:ficshelf/database/fics_dao.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/utils/settings.dart';
import 'package:ficshelf/services/auto_sync_service.dart';
import 'package:ficshelf/services/connection_service.dart';
import 'package:ficshelf/services/sync_service.dart';
import 'package:ficshelf/services/user_service.dart';
import 'package:ficshelf/utils/design_tokens.dart';
import 'package:ficshelf/utils/error_reporter.dart';
import 'package:ficshelf/utils/run_confirmed_action.dart';
import 'package:file_picker/file_picker.dart';
import 'package:file_saver/file_saver.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:ficshelf/router.gr.dart';
import 'package:intl/intl.dart';
import 'package:legalize/legalize.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

@RoutePage()
class SettingsScreen extends HookWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final database = getIt<Database>();
    final ficsDao = getIt<FicsDao>();
    final auth = getIt<Auth>();

    final userService = getIt<UserService>();
    final user = useValueListenable(userService.currentUser);

    final settings = getIt<Settings>();
    final biometricsEnabled = useValueListenable(settings.biometricsEnabled);
    final biometricAvailable = useValueListenable(settings.biometricsAvailable);
    final bookFusion = useValueListenable(settings.bookFusion);
    final ao3 = useValueListenable(settings.ao3);
    final kindleEmail = useValueListenable(settings.kindleEmail);

    final syncService = getIt<SyncService>();
    final isSyncing = useValueListenable(syncService.isSyncing);
    final lastSyncAt = useValueListenable(syncService.lastSyncAt);

    final autoSyncService = getIt<AutoSyncService>();
    final autoSyncRunning = useValueListenable(autoSyncService.isRunning);

    final connectionService = getIt<ConnectionService>();
    final isConnected = useValueListenable(connectionService.isConnected);

    final errorReporter = getIt<ErrorReporter>();

    final ficCount = useStream(useMemoized(() => ficsDao.queryFicCount().watchSingleOrNull()));
    final configuredTone = context.semanticColors.finished;

    final tapCount = useState(0);

    void onTotalFicsTapped() {
      tapCount.value++;
      if (tapCount.value >= 5) {
        tapCount.value = 0;
        Navigator.of(
          context,
        ).push(MaterialPageRoute(builder: (context) => const SettingsWordCloud()));
      }
    }

    Future<void> exportData() async {
      AppNotifications.showInfo(context, 'Exporting fics and shelves...');
      try {
        final data = await database.exportLibraryData();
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
            AppNotifications.showSuccess(context, 'Library exported to $path');
          } else {
            AppNotifications.showInfo(context, 'Export cancelled.');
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
          withData: true,
        );

        if (result != null && result.files.single.bytes != null) {
          if (context.mounted) {
            AppNotifications.showInfo(context, 'Importing fics and shelves...');
          }

          final String jsonString = utf8.decode(result.files.single.bytes!);
          final Object? decodedJson = jsonDecode(jsonString);

          await database.importLibraryData(decodedJson);

          if (context.mounted) {
            AppNotifications.showSuccess(context, 'Library imported successfully!');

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

            return CustomDialog(
              icon: Icons.lock_reset_rounded,
              title: 'Update Password',
              body: 'Enter your new password below. Make sure it\'s at least 6 characters long.',
              content: Form(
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
              primaryActionLabel: 'Update Password',
              primaryActionIcon: Icons.check_rounded,
              onPrimaryAction: () {
                if (formKey.currentState!.validate()) {
                  Navigator.pop(context, true);
                }
              },
              onSecondaryAction: () => Navigator.pop(context),
            );
          },
        ),
      );

      if (confirmed == true && context.mounted) {
        try {
          await auth.updateUser(UserAttributes(password: controller.text));
          if (context.mounted) {
            AppNotifications.showSuccess(context, 'Password updated successfully!');
          }
        } catch (e) {
          if (context.mounted) {
            AppNotifications.showError(context, 'Error updating password: $e');
          }
        }
      }
    }

    Future<void> deleteAccount() async {
      final didDelete = await runConfirmedAction(
        context,
        icon: Icons.person_remove_rounded,
        title: 'Delete Account?',
        body:
            'This action is irreversible and will delete all your fic data. Are you absolutely sure?',
        confirmLabel: 'Delete Permanently',
        confirmIcon: Icons.delete_forever_rounded,
        isDestructive: true,
        action: () async {
          await Supabase.instance.client.rpc('delete_user');
          await auth.signOut();
        },
        errorMessage: 'Error deleting account',
        errorReporter: errorReporter,
      );

      if (didDelete && context.mounted) {
        context.router.replaceAll([const LoginRoute()]);
      }
    }

    Future<void> deleteAllData() async {
      await runConfirmedAction(
        context,
        icon: Icons.auto_delete_rounded,
        title: 'Delete All Data?',
        body: 'This will permanently remove all fics from your library. This cannot be undone.',
        confirmLabel: 'Delete All',
        confirmIcon: Icons.delete_sweep_rounded,
        isDestructive: true,
        action: () async {
          if (user?.isOnline == true) {
            await syncService.deleteAllFics();
          } else {
            await ficsDao.deleteAllFics();
          }
        },
        successMessage: 'All data deleted successfully!',
        errorMessage: 'Error deleting all data',
        errorReporter: errorReporter,
      );
    }

    return Scaffold(
      appBar: AppBar(automaticallyImplyLeading: false, title: const Text('Settings')),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: .stretch,
          children: AnimateList(
            interval: 100.ms,
            effects: [
              const FadeEffect(duration: Duration(milliseconds: 400)),
              const SlideEffect(begin: Offset(0, 0.05), curve: Curves.easeOutQuad),
            ],
            children: [
              AppSection(
                header: const AppSectionHeader(
                  title: "General",
                  subtitle: "App appearance and information",
                ),
                child: Column(
                  children: [
                    SettingsTile(
                      isTop: true,
                      leading: const Icon(Icons.info_outline),
                      title: 'About FicShelf',
                      onTap: () => context.navigateTo(const AboutRoute()),
                    ),
                    const SizedBox(height: 2),
                    SettingsTile(
                      leading: const Icon(Icons.fingerprint),
                      title: 'Fingerprint Lock',
                      subtitle: 'Lock the app on startup',
                      trailing: Switch(
                        value: biometricsEnabled,
                        onChanged: biometricAvailable
                            ? (bool value) => settings.biometricsEnabled.value = value
                            : null,
                      ),
                      onTap: biometricAvailable
                          ? () =>
                                settings.biometricsEnabled.value = !settings.biometricsEnabled.value
                          : null,
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        SettingsTile(
                          isRight: false,
                          isBottom: true,
                          padding: const .only(left: 8, right: 1),
                          leading: const Icon(Icons.upload),
                          title: 'Import Data',
                          subtitle: 'Import user data',
                          onTap: importData,
                        ).expanded(),
                        SettingsTile(
                          isLeft: false,
                          isBottom: true,
                          padding: const .only(left: 1, right: 8),
                          leading: const Icon(Icons.download),
                          title: 'Export Data',
                          subtitle: 'Export user data',
                          onTap: exportData,
                        ).expanded(),
                      ],
                    ),
                  ],
                ),
              ),

              AppSection(
                header: const AppSectionHeader(
                  title: "Account",
                  subtitle: "Profile details and data management",
                ),
                child: Column(
                  children: [
                    if (user?.isOnline == true) ...[
                      SettingsTile(
                        isTop: true,
                        leading: const Icon(Icons.email),
                        title: 'Email',
                        subtitle: user?.email ?? 'N/A',
                      ),
                      const SizedBox(height: 2),
                    ],
                    Row(
                      children: [
                        SettingsTile(
                          isTop: user?.isOnline == false,
                          padding: const .only(left: 8, right: 1),
                          leading: const Icon(Icons.calendar_today),
                          isRight: false,
                          title: 'Registered',
                          subtitle: user?.createdAt != null
                              ? DateFormat.yMMMd().format(user!.createdAt.toLocal())
                              : 'N/A',
                          isLeft: true,
                        ).expanded(),
                        SettingsTile(
                          padding: const .only(left: 1, right: 8),
                          isTop: user?.isOnline == false,
                          isLeft: false,
                          leading: const Icon(Icons.numbers),
                          title: 'Total Fics',
                          subtitle: ficCount.hasData ? ficCount.data.toString() : "...",
                          isRight: true,
                          onTap: onTotalFicsTapped,
                        ).expanded(),
                      ],
                    ),
                    if (user?.isOnline == true) ...[
                      const SizedBox(height: 2),
                      SettingsTile(
                        leading: const Icon(Icons.cloud_sync),
                        title: autoSyncRunning ? 'Sync Manually' : 'Sync with Cloud',
                        subtitle: lastSyncAt != null
                            ? 'Last sync: ${DateFormat.yMMMd().add_jm().format(lastSyncAt.toLocal())}'
                            : 'Never synced',
                        trailing: isSyncing
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : null,
                        disabled: !isConnected,
                        onTap: () async {
                          if (isSyncing) return;

                          try {
                            final result = await syncService.sync(user!.id);

                            if (context.mounted) {
                              if (result > 0) {
                                AppNotifications.showSuccess(
                                  context,
                                  'Successfully synced $result items',
                                );
                              } else {
                                AppNotifications.showInfo(context, 'Nothing to sync');
                              }
                            }
                          } catch (e, stackTrace) {
                            if (context.mounted) {
                              errorReporter.handle(
                                e,
                                stackTrace,
                                context: context,
                                message: 'Error syncing data',
                              );
                            }
                          }
                        },
                      ),
                      const SizedBox(height: 2),
                      SettingsTile(
                        leading: const Icon(Icons.lock_outline),
                        title: 'Change Password',
                        disabled: !isConnected,
                        onTap: () async {
                          updatePassword();
                        },
                      ),
                    ],
                    const SizedBox(height: 2),
                    SettingsTile(
                      isBottom: true,
                      leading: const Icon(Icons.logout),
                      title: 'Log Out',
                      onTap: () async {
                        context.router.replaceAll([const LogoutRoute()]);
                      },
                    ),
                  ],
                ),
              ),

              AppSection(
                header: const AppSectionHeader(
                  title: "Integrations",
                  subtitle: "Reading apps and share destinations",
                ),
                child: Column(
                  children: [
                    SettingsTile(
                      isTop: true,
                      leading: const Icon(Icons.cloud_upload_rounded),
                      title: 'BookFusion',
                      subtitle: bookFusion.hasApiKey ? 'API key saved' : 'Add API key',
                      trailing: Icon(
                        bookFusion.hasApiKey
                            ? Icons.check_circle_rounded
                            : Icons.chevron_right_rounded,
                        color: bookFusion.hasApiKey
                            ? configuredTone.color
                            : context.onSurfaceVariant,
                      ),
                      onTap: () => showBookFusionSettingsDialog(context, settings),
                    ),
                    const SizedBox(height: 2),
                    SettingsTile(
                      leading: const Icon(Icons.key_rounded),
                      title: 'AO3 Session',
                      subtitle: ao3.hasSession ? 'Session token saved' : 'Add session token',
                      trailing: Icon(
                        ao3.hasSession ? Icons.check_circle_rounded : Icons.chevron_right_rounded,
                        color: ao3.hasSession ? configuredTone.color : context.onSurfaceVariant,
                      ),
                      onTap: () => showAo3SessionSettingsDialog(context, settings),
                    ),
                    const SizedBox(height: 2),
                    SettingsTile(
                      isBottom: true,
                      leading: const Icon(Icons.tablet_mac_rounded),
                      title: 'Kindle Email',
                      subtitle: kindleEmail.isConfigured
                          ? '${kindleEmail.kindleEmail} via ${kindleEmail.smtpHost}'
                          : 'Add custom SMTP settings',
                      trailing: Icon(
                        kindleEmail.isConfigured
                            ? Icons.check_circle_rounded
                            : Icons.chevron_right_rounded,
                        color: kindleEmail.isConfigured
                            ? configuredTone.color
                            : context.onSurfaceVariant,
                      ),
                      onTap: () => showKindleEmailSettingsDialog(context, settings),
                    ),
                  ],
                ),
              ),

              AppSection(
                header: const AppSectionHeader(
                  title: "Danger Zone",
                  subtitle: "Destructive actions",
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        if (user?.isOnline == true)
                          SettingsTile(
                            isTop: true,
                            isBottom: true,
                            isRight: false,
                            padding: const .only(left: 8, right: 1),
                            leading: Icon(Icons.delete_sweep, color: context.error),
                            title: 'Delete All Data',
                            subtitle: 'Delete all fics',
                            onTap: deleteAllData,
                          ).expanded(),
                        SettingsTile(
                          isTop: true,
                          isBottom: true,
                          isLeft: user?.isOnline != true,
                          padding: .only(left: user?.isOnline != true ? 8 : 1, right: 8),
                          leading: Icon(Icons.person_remove, color: context.error),
                          title: 'Delete Account',
                          subtitle: 'Delete account',
                          disabled: !isConnected,
                          onTap: deleteAccount,
                        ).expanded(),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 120),
            ],
          ),
        ),
      ),
    );
  }
}
