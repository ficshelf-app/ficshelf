import 'dart:io' show Platform;

import 'package:ficshelf/core/database/refresh_dao.dart';
import 'package:ficshelf/services/fic_refresh_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:injectable/injectable.dart';

const _notificationId = 1;
const _progressId = 2;
const _maxLines = 6;

AndroidNotificationDetails _channel({
  StyleInformation? style,
  bool ongoing = false,
  int? progress,
  int maxProgress = 0,
}) => AndroidNotificationDetails(
  'fic_updates',
  'Fic updates',
  channelDescription: 'New chapters and completed fics',
  playSound: false,
  enableVibration: false,
  styleInformation: style,
  ongoing: ongoing,
  onlyAlertOnce: ongoing,
  showProgress: progress != null,
  progress: progress ?? 0,
  maxProgress: maxProgress,
);

typedef UpdateSummary = ({
  String title,
  String body,
  List<String> lines,
  String? more,
  String? payload,
});

UpdateSummary summarizeUpdates(List<UnseenUpdateFic> updates, {int maxLines = _maxLines}) {
  final shown = updates.take(maxLines);
  final hidden = updates.length - shown.length;
  return (
    title: updates.length == 1 ? '1 fic updated' : '${updates.length} fics updated',
    body: [for (final (:fic, update: _) in updates) fic.title].join(', '),
    lines: [
      for (final (:fic, :update) in shown)
        '${fic.title} · ${fic.author}: ${switch (update) {
          .newChapters => 'new chapters',
          .completed => 'completed',
        }}',
    ],
    more: hidden > 0 ? '+$hidden more' : null,
    payload: updates.length == 1 ? updates.single.fic.id : null,
  );
}

@singleton
class RefreshNotifications {
  new(this._refreshDao);
  final RefreshDao _refreshDao;
  final _plugin = FlutterLocalNotificationsPlugin();

  bool get _isAndroid => !kIsWeb && Platform.isAndroid;
  bool get _isIOS => !kIsWeb && Platform.isIOS;
  bool get _supported => _isAndroid || _isIOS;

  Future<void> initialize({DidReceiveNotificationResponseCallback? onTap}) async {
    if (!_supported) return;
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
      onDidReceiveNotificationResponse: onTap,
    );
  }

  Future<NotificationResponse?> launchResponse() async {
    if (!_supported) return null;
    final details = await _plugin.getNotificationAppLaunchDetails();
    return details?.didNotificationLaunchApp == true ? details?.notificationResponse : null;
  }

  Future<void> requestPermission() async {
    if (!_supported) return;
    await _plugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
    await _plugin
        .resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>()
        ?.requestPermissions(alert: true, badge: true);
  }

  Future<void> showUpdates() async {
    if (!_supported) return;
    final updates = await _refreshDao.watchUnseenUpdateFics().first;
    if (updates.isEmpty) return;
    final summary = summarizeUpdates(updates);
    await _plugin.show(
      id: _notificationId,
      title: summary.title,
      body: _isIOS ? [...summary.lines, ?summary.more].join('\n') : summary.body,
      payload: summary.payload,
      notificationDetails: NotificationDetails(
        android: _channel(
          style: InboxStyleInformation(
            summary.lines,
            contentTitle: summary.title,
            summaryText: summary.more,
          ),
        ),
        iOS: const DarwinNotificationDetails(presentSound: false),
      ),
    );
  }

  Future<void> showProgress(RefreshProgress progress) async {
    if (!_isAndroid) return;
    await _plugin.show(
      id: _progressId,
      title: 'Checking for updates',
      body: 'Checked ${progress.checked} of ${progress.total}',
      notificationDetails: NotificationDetails(
        android: _channel(ongoing: true, progress: progress.checked, maxProgress: progress.total),
      ),
    );
  }

  Future<void> clearProgress() async {
    if (!_isAndroid) return;
    await _plugin.cancel(id: _progressId);
  }
}
