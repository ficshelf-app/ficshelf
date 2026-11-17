import 'dart:async';
import 'dart:convert';

import 'package:auto_route/auto_route.dart';
import 'package:ficfetch/ficfetch.dart' show Site;
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/database/fics_dao.dart';
import 'package:ficshelf/core/network/dto/app_user.dart';
import 'package:ficshelf/core/utils/app_notifications.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/utils/downloads.dart';
import 'package:ficshelf/core/utils/error_reporter.dart';
import 'package:ficshelf/core/utils/run_confirmed_action.dart';
import 'package:ficshelf/core/utils/settings.dart';
import 'package:ficshelf/core/widgets/m3e_surfaces.dart';
import 'package:ficshelf/features/auth/logout_screen.dart' show LogoutScreen;
import 'package:ficshelf/features/settings/widgets/ao3_settings_sheet.dart';
import 'package:ficshelf/features/settings/widgets/bookfusion_settings_sheet.dart';
import 'package:ficshelf/features/settings/widgets/ffn_settings_sheet.dart';
import 'package:ficshelf/features/settings/widgets/settings_word_cloud.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/router.gr.dart';
import 'package:ficshelf/services/background_refresh.dart';
import 'package:ficshelf/services/connection_service.dart';
import 'package:ficshelf/services/fic_refresh_service.dart';
import 'package:ficshelf/services/refresh_notifications.dart';
import 'package:ficshelf/services/sync_service.dart';
import 'package:ficshelf/services/trash_service.dart';
import 'package:ficshelf/services/user_service.dart';
import 'package:file_picker/file_picker.dart';
import 'package:file_saver/file_saver.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:legalize/legalize.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

typedef SettingsControllerState = ({
  AppUser? user,
  bool biometricsEnabled,
  bool biometricsAvailable,
  bool hasBookFusionApiKey,
  bool hasAo3SessionToken,
  bool hasFfnSession,
  bool fichubEnabled,
  bool raceSources,
  bool checkOngoingFics,
  bool refreshWifiOnly,
  bool isSyncing,
  RefreshProgress? refreshProgress,
  DateTime? lastSyncAt,
  String? syncError,
  bool isConnected,
  AsyncSnapshot<int?> ficCount,
  VoidCallback onOpenAbout,
  ValueChanged<bool> onBiometricsToggled,
  Future<void> Function() onImportData,
  Future<void> Function() onExportData,
  void Function() onOpenWordCloud,
  Future<void> Function() onSyncNow,
  Future<void> Function() onCheckUpdates,
  Future<void> Function() onChangePassword,
  VoidCallback onLogout,
  Future<void> Function() onDeleteAllData,
  Future<void> Function() onDeleteAccount,
  VoidCallback onOpenBookFusionSettings,
  VoidCallback onOpenAo3Settings,
  VoidCallback onOpenFfnSettings,
  ValueChanged<bool> onFichubToggled,
  ValueChanged<bool> onRaceSourcesToggled,
  ValueChanged<bool> onCheckOngoingFicsToggled,
  ValueChanged<bool> onRefreshWifiOnlyToggled,
});

SettingsControllerState useSettingsController() {
  final context = useContext();
  final database = getIt<Database>();
  final ficsDao = getIt<FicsDao>();
  final auth = getIt<Auth>();
  final userService = getIt<UserService>();
  final user = useValueListenable(userService.currentUser);
  final settings = getIt<Settings>();
  final biometricsEnabled = useValueListenable(settings.biometricsEnabled);
  final biometricsAvailable = useValueListenable(settings.biometricsAvailable);
  final hasBookFusionApiKey = useValueListenable(settings.hasBookFusionApiKey);
  final hasAo3SessionToken = useValueListenable(settings.hasAo3SessionToken);
  final hasFfnSession = useValueListenable(settings.hasFfnSession);
  final fichubEnabled = useValueListenable(settings.fichubEnabled);
  final raceSources = useValueListenable(settings.raceSources);
  final checkOngoingFics = useValueListenable(settings.checkOngoingFics);
  final refreshWifiOnly = useValueListenable(settings.refreshWifiOnly);
  final notifications = getIt<RefreshNotifications>();
  final sweepScheduler = getIt<SweepScheduler>();
  final syncService = getIt<SyncService>();
  final trashService = getIt<TrashService>();
  final isSyncing = useValueListenable(syncService.isSyncing);
  final lastSyncAt = useValueListenable(syncService.lastSyncAt);
  final syncError = useValueListenable(syncService.lastError);
  final connectionService = getIt<ConnectionService>();
  final isConnected = useValueListenable(connectionService.isConnected);
  final errorReporter = getIt<ErrorReporter>();
  final ficCount = useStream(useMemoized(() => ficsDao.queryFicCount().watchSingleOrNull()));
  final tapCount = useState(0);
  final refreshService = getIt<FicRefreshService>();
  final refreshProgress = useValueListenable(refreshService.progress);

  final onOpenAbout = useCallback(() {
    context.navigateTo(const AboutRoute());
  }, [context]);

  final onBiometricsToggled = useCallback((bool value) {
    settings.biometricsEnabled.value = value;
  }, [settings]);

  final onOpenWordCloud = useCallback(() {
    tapCount.value++;
    if (tapCount.value < 5) return;
    tapCount.value = 0;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (dialogContext) => SettingsWordCloud(tagsFuture: ficsDao.getTagWordCloud()),
      ),
    );
  }, [context, ficsDao, tapCount]);

  final onExportData = useCallback(() async {
    AppNotifications.showInfo(context, 'Exporting fics and shelves...');
    try {
      final data = await database.exportLibraryData();
      final jsonString = jsonEncode(data);

      final fileName = legalizeFilename(
        'ficshelf_export_${DateTime.now().toIso8601String().split('.').first}',
      );

      final path = await (kIsWeb ? FileSaver.instance.saveFile : FileSaver.instance.saveAs)(
        name: fileName,
        bytes: utf8.encode(jsonString),
        fileExtension: 'json',
        mimeType: .json,
      );

      if (context.mounted) {
        if (path != null && path.isNotEmpty) {
          AppNotifications.showSuccess(
            context,
            'Library exported to ${savedLocation(path, '$fileName.json')}',
          );
        } else {
          AppNotifications.showInfo(context, 'Export cancelled.');
        }
      }
    } catch (e, stackTrace) {
      if (context.mounted) {
        errorReporter.handle(e, stackTrace, context: context, message: 'Error exporting data: $e');
      }
    }
  }, [context, database, errorReporter]);

  final onImportData = useCallback(() async {
    try {
      final files = await FilePicker.pickFiles(type: .custom, allowedExtensions: ['json']);

      if (files.isNotEmpty) {
        final bytes = await files.single.readAsBytes();
        if (context.mounted) {
          AppNotifications.showInfo(context, 'Importing fics and shelves...');
        }

        final jsonString = utf8.decode(bytes);
        final decodedJson = jsonDecode(jsonString);

        await database.importLibraryData(decodedJson);

        if (context.mounted) {
          AppNotifications.showSuccess(context, 'Library imported successfully!');
        }
      }
    } catch (e, stackTrace) {
      if (context.mounted) {
        errorReporter.handle(e, stackTrace, context: context, message: 'Error importing data: $e');
      }
    }
  }, [context, database, errorReporter]);

  final onChangePassword = useCallback(() async {
    final controller = TextEditingController();
    final confirmController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    final confirmed = await M3EDialog.show<bool>(
      context,
      dialog: Builder(
        builder: (dialogContext) {
          return M3ESurface(
            child: M3EDialog(
              icon: const Icon(M3EIcons.lock_reset),
              title: 'Update Password',
              content: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: .min,
                  children: [
                    Text(
                      "Enter your new password below. Make sure it's at least 6 characters long.",
                      style: M3ETheme.of(dialogContext).typeScale.bodyMedium,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    M3ETextFormField(
                      controller: controller,
                      label: 'New Password',
                      obscureText: true,
                      showPasswordToggle: true,
                      leading: const Icon(M3EIcons.lock_outline, size: AppIconSize.md),
                      validator: (val) => (val?.length ?? 0) < 6 ? 'Minimum 6 characters' : null,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    M3ETextFormField(
                      controller: confirmController,
                      label: 'Confirm Password',
                      obscureText: true,
                      showPasswordToggle: true,
                      leading: const Icon(M3EIcons.lock_outline, size: AppIconSize.md),
                      validator: (val) {
                        if (val != controller.text) return 'Passwords do not match';
                        return null;
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                M3EButton.text(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                M3EButton.icon(
                  onPressed: () {
                    if (formKey.currentState!.validate()) {
                      Navigator.pop(dialogContext, true);
                    }
                  },
                  icon: const Icon(M3EIcons.check),
                  label: const Text('Update Password'),
                ),
              ],
            ),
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
  }, [context, auth]);

  final onDeleteAccount = useCallback(() async {
    if (user?.isOffline == true) {
      await confirmLogoutAndLeave(context, isOffline: true);
      return;
    }

    final didDelete = await runConfirmedAction(
      context,
      icon: M3EIcons.person_remove_rounded,
      title: 'Delete Account?',
      body:
          'This action is irreversible and will delete all your fic data. Are you absolutely sure?',
      confirmLabel: 'Delete Permanently',
      confirmIcon: M3EIcons.delete_forever_rounded,
      isDestructive: true,
      action: () async {
        await Supabase.instance.client.rpc<void>('delete_user');
        await auth.signOut();
      },
      errorMessage: 'Error deleting account',
      errorReporter: errorReporter,
    );

    if (didDelete && context.mounted) {
      unawaited(context.router.replaceAll([const LoginRoute()]));
    }
  }, [context, auth, errorReporter, user]);

  final onDeleteAllData = useCallback(() async {
    await runConfirmedAction(
      context,
      icon: M3EIcons.auto_delete_rounded,
      title: 'Delete All Data?',
      body: 'This will permanently remove all fics from your library. This cannot be undone.',
      confirmLabel: 'Delete All',
      confirmIcon: M3EIcons.delete_sweep_rounded,
      isDestructive: true,
      action: () async {
        if (user?.isOnline == true) {
          await trashService.deleteAllFics();
        } else {
          await ficsDao.deleteAllFics();
        }
      },
      successMessage: 'All data deleted successfully!',
      errorMessage: 'Error deleting all data',
      errorReporter: errorReporter,
    );
  }, [context, errorReporter, ficsDao, trashService, user]);

  final onSyncNow = useCallback(() async {
    if (isSyncing || user?.isOnline != true) return;

    try {
      final result = await syncService.sync(user!.id);

      if (context.mounted) {
        if (result > 0) {
          AppNotifications.showSuccess(context, 'Successfully synced $result items');
        } else {
          AppNotifications.showInfo(context, 'Nothing to sync');
        }
      }
    } catch (e, stackTrace) {
      if (context.mounted) {
        errorReporter.handle(e, stackTrace, context: context, message: 'Error syncing data');
      }
    }
  }, [context, errorReporter, isSyncing, syncService, user]);

  final onCheckUpdates = useCallback(() async {
    void publishProgress() {
      if (refreshService.progress.value case final progress?) {
        unawaited(notifications.showProgress(progress));
      }
    }

    refreshService.progress.addListener(publishProgress);
    publishProgress();
    try {
      final report = await refreshService.run(budget: const Duration(hours: 1), force: true);
      AppNotifications.showGlobal(_describeRefresh(report));
    } catch (e, stackTrace) {
      errorReporter.log(e, stackTrace);
      AppNotifications.showGlobal('Error checking for updates');
    } finally {
      refreshService.progress.removeListener(publishProgress);
      await notifications.clearProgress();
    }
  }, [errorReporter, refreshService, notifications]);

  final onLogout = useCallback(() async {
    await confirmLogoutAndLeave(context, isOffline: user?.isOffline == true);
  }, [context, user]);

  final onOpenBookFusionSettings = useCallback(() {
    showBookFusionSettingsSheet(context, settings);
  }, [context, settings]);

  final onOpenAo3Settings = useCallback(() {
    showAo3SessionSettingsSheet(context, settings);
  }, [context, settings]);

  final onOpenFfnSettings = useCallback(() {
    showFfnSessionSettingsSheet(context, settings);
  }, [context, settings]);

  final onFichubToggled = useCallback((bool value) {
    settings.fichubEnabled.value = value;
  }, [settings]);

  final onRaceSourcesToggled = useCallback((bool value) {
    settings.raceSources.value = value;
  }, [settings]);

  final onCheckOngoingFicsToggled = useCallback((bool value) {
    settings.checkOngoingFics.value = value;
    unawaited(
      value
          ? notifications.requestPermission().then((_) => sweepScheduler.schedule())
          : sweepScheduler.cancel(),
    );
  }, [settings, notifications, sweepScheduler]);

  final onRefreshWifiOnlyToggled = useCallback((bool value) {
    settings.refreshWifiOnly.value = value;
    unawaited(sweepScheduler.schedule());
  }, [settings, sweepScheduler]);

  return (
    user: user,
    biometricsEnabled: biometricsEnabled,
    biometricsAvailable: biometricsAvailable,
    hasBookFusionApiKey: hasBookFusionApiKey,
    hasAo3SessionToken: hasAo3SessionToken,
    hasFfnSession: hasFfnSession,
    fichubEnabled: fichubEnabled,
    raceSources: raceSources,
    checkOngoingFics: checkOngoingFics,
    refreshWifiOnly: refreshWifiOnly,
    isSyncing: isSyncing,
    refreshProgress: refreshProgress,
    lastSyncAt: lastSyncAt,
    syncError: syncError,
    isConnected: isConnected,
    ficCount: ficCount,
    onOpenAbout: onOpenAbout,
    onBiometricsToggled: onBiometricsToggled,
    onImportData: onImportData,
    onExportData: onExportData,
    onOpenWordCloud: onOpenWordCloud,
    onSyncNow: onSyncNow,
    onCheckUpdates: onCheckUpdates,
    onChangePassword: onChangePassword,
    onLogout: onLogout,
    onDeleteAllData: onDeleteAllData,
    onDeleteAccount: onDeleteAccount,
    onOpenBookFusionSettings: onOpenBookFusionSettings,
    onOpenAo3Settings: onOpenAo3Settings,
    onOpenFfnSettings: onOpenFfnSettings,
    onFichubToggled: onFichubToggled,
    onRaceSourcesToggled: onRaceSourcesToggled,
    onCheckOngoingFicsToggled: onCheckOngoingFicsToggled,
    onRefreshWifiOnlyToggled: onRefreshWifiOnlyToggled,
  );
}

String _describeRefresh(RefreshReport report) => switch (report) {
  RefreshSkipped() => 'Already checking for updates',
  RefreshFinished(checked: 0, cooledDown: Set(isEmpty: true)) => 'No ongoing fics to check',
  RefreshFinished(:final checked, :final updates, :final failed, :final cooledDown) => [
    'Checked $checked ${checked == 1 ? 'fic' : 'fics'}',
    '${updates.length} updated',
    if (failed > 0) '$failed failed',
    if (cooledDown.isNotEmpty) '${cooledDown.map(_siteLabel).join(', ')} paused',
  ].join(' · '),
};

String _siteLabel(Site site) => switch (site) {
  .ao3 => 'AO3',
  .ffn => 'FanFiction.net',
  .siye => 'SIYE',
};

/// Confirms the offline data-loss warning, then hands off to [LogoutRoute].
///
/// The confirmation runs *before* navigating on purpose. [LogoutRoute] is
/// entered with `router.replaceAll`, which discards every route beneath it, so
/// a cancel performed after arriving has nothing left to pop back to and would
/// strand the user on [LogoutScreen]'s bare spinner. Cancelling here simply
/// does nothing, which leaves the caller exactly where it was.
Future<void> confirmLogoutAndLeave(BuildContext context, {required bool isOffline}) async {
  if (isOffline) {
    final confirmed = await runConfirmedAction(
      context,
      icon: M3EIcons.warning_rounded,
      title: 'Data Loss Warning',
      body: 'You are using the app in offline mode. Logging out will permanently delete all your data as there is no cloud backup.',
      confirmLabel: 'Delete Everything',
      confirmIcon: M3EIcons.delete_forever_outlined,
      isDestructive: true,
      barrierDismissible: false,
      action: () async {},
    );

    if (!confirmed) return;
  }

  if (context.mounted) {
    unawaited(context.router.replaceAll([const LogoutRoute()]));
  }
}
