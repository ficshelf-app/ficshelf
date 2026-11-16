import 'dart:io' show Platform;

import 'package:ficshelf/bootstrap.dart';
import 'package:ficshelf/core/environments.dart';
import 'package:ficshelf/core/utils/settings.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/services/fic_refresh_service.dart';
import 'package:ficshelf/services/refresh_notifications.dart';
import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';
import 'package:workmanager/workmanager.dart';

const _sweepName = 'ficshelf.refresh_sweep';
const _sweepBudget = Duration(minutes: 8);
const _iosRepeatDelay = Duration(hours: 12);

@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((_, _) async {
    try {
      await bootstrapCore(environment: backgroundEnvironment);
      await _sweep();
    } catch (error, stackTrace) {
      debugPrint('[refresh] background sweep failed: $error\n$stackTrace');
    }
    return true;
  });
}

Future<void> _sweep() async {
  if (!getIt<Settings>().checkOngoingFics.value) return;
  try {
    final report = await getIt<FicRefreshService>().run(budget: _sweepBudget);
    if (report case RefreshFinished(updates: [_, ...])) {
      final notifications = getIt<RefreshNotifications>();
      await notifications.initialize();
      await notifications.showUpdates();
    }
  } finally {
    if (Platform.isIOS) await getIt<SweepScheduler>().schedule(after: _iosRepeatDelay);
  }
}

@singleton
class SweepScheduler {
  new(this._settings);
  final Settings _settings;

  bool get _supported => !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  Future<void> initialize() async {
    if (!_supported) return;
    await Workmanager().initialize(callbackDispatcher);
    if (_settings.checkOngoingFics.value) await schedule();
  }

  Future<void> schedule({Duration? after}) async {
    if (!_supported) return;
    if (Platform.isIOS) {
      await Workmanager().registerProcessingTask(
        _sweepName,
        _sweepName,
        initialDelay: after,
        constraints: Constraints(networkType: .connected, requiresCharging: true),
      );
      return;
    }
    await Workmanager().registerPeriodicTask(
      _sweepName,
      _sweepName,
      frequency: const Duration(hours: 24),
      constraints: Constraints(
        networkType: _settings.refreshWifiOnly.value ? .unmetered : .connected,
        requiresCharging: true,
        requiresDeviceIdle: true,
      ),
      existingWorkPolicy: .update,
    );
  }

  Future<void> cancel() async {
    if (!_supported) return;
    await Workmanager().cancelByUniqueName(_sweepName);
  }
}
