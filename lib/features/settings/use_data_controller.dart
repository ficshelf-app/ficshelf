import 'dart:async';
import 'dart:convert';

import 'package:ficfetch/ficfetch.dart' show Site;
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/utils/app_notifications.dart';
import 'package:ficshelf/core/utils/downloads.dart';
import 'package:ficshelf/core/utils/error_reporter.dart';
import 'package:ficshelf/core/utils/settings.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/services/background_refresh.dart';
import 'package:ficshelf/services/fic_refresh_service.dart';
import 'package:ficshelf/services/refresh_notifications.dart';
import 'package:file_picker/file_picker.dart';
import 'package:file_saver/file_saver.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:intl/intl.dart';
import 'package:legalize/legalize.dart';

typedef DataControllerState = ({
  bool checkOngoingFics,
  bool refreshWifiOnly,
  RefreshProgress? refreshProgress,
  String? refreshStatus,
  Future<void> Function() onImportData,
  Future<void> Function() onExportData,
  Future<void> Function() onCheckUpdates,
  ValueChanged<bool> onCheckOngoingFicsToggled,
  ValueChanged<bool> onRefreshWifiOnlyToggled,
});

DataControllerState useDataController() {
  final context = useContext();
  final database = getIt<Database>();
  final settings = getIt<Settings>();
  final errorReporter = getIt<ErrorReporter>();
  final notifications = getIt<RefreshNotifications>();
  final sweepScheduler = getIt<SweepScheduler>();
  final refreshService = getIt<FicRefreshService>();
  final checkOngoingFics = useValueListenable(settings.checkOngoingFics);
  final refreshWifiOnly = useValueListenable(settings.refreshWifiOnly);
  final refreshProgress = useValueListenable(refreshService.progress);
  final statusFuture = useMemoized(refreshService.readStatus, [refreshProgress == null]);
  final refreshStatus = useFuture(statusFuture).data;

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
          AppNotifications.showInfo(context, 'Export cancelled');
        }
      }
    } catch (e, stackTrace) {
      if (context.mounted) {
        errorReporter.handle(e, stackTrace, context: context);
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
          AppNotifications.showSuccess(context, 'Library imported');
        }
      }
    } catch (e, stackTrace) {
      if (context.mounted) {
        errorReporter.handle(e, stackTrace, context: context);
      }
    }
  }, [context, database, errorReporter]);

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
      AppNotifications.showGlobal("Couldn't check for updates. Try again");
    } finally {
      refreshService.progress.removeListener(publishProgress);
      await notifications.clearProgress();
    }
  }, [errorReporter, refreshService, notifications]);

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
    checkOngoingFics: checkOngoingFics,
    refreshWifiOnly: refreshWifiOnly,
    refreshProgress: refreshProgress,
    refreshStatus: refreshStatus == null ? null : _describeStatus(refreshStatus, DateTime.now()),
    onImportData: onImportData,
    onExportData: onExportData,
    onCheckUpdates: onCheckUpdates,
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

String? _describeStatus(RefreshStatus status, DateTime now) {
  final parts = [
    if (status.lastSweepAt case final at?) ...[
      'Last checked ${_ago(now.difference(at))}',
      '${status.lastUpdates} ${status.lastUpdates == 1 ? 'update' : 'updates'}',
    ],
    for (final MapEntry(key: site, value: until) in status.pausedUntil.entries)
      '${_siteLabel(site)} paused until ${DateFormat.jm().format(until)}',
  ];
  return parts.isEmpty ? null : parts.join(' · ');
}

String _ago(Duration elapsed) => switch (elapsed) {
  Duration(inMinutes: < 1) => 'just now',
  Duration(inHours: < 1, :final inMinutes) => '${inMinutes}m ago',
  Duration(inDays: < 1, :final inHours) => '${inHours}h ago',
  Duration(:final inDays) => '${inDays}d ago',
};

String _siteLabel(Site site) => switch (site) {
  .ao3 => 'AO3',
  .ffn => 'FanFiction.net',
  .siye => 'SIYE',
};
