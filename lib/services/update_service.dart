import 'dart:convert';
import 'dart:io' show Platform;

import 'package:ficshelf/core/app_info.dart';
import 'package:ficshelf/core/environments.dart';
import 'package:ficshelf/core/utils/settings.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:injectable/injectable.dart';

typedef AvailableUpdate = ({String version, String url});

@Environment(appEnvironment)
@singleton
class UpdateService {
  new(
    this._settings,
    this._http, {
    String? currentVersion,
    DateTime Function()? now,
    bool? isAndroidOverride,
  }) : _currentVersion = currentVersion ?? appVersion,
       _now = now ?? DateTime.now,
       _isAndroid = isAndroidOverride ?? (!kIsWeb && Platform.isAndroid) {
    _syncFromCache();
  }

  @factoryMethod
  static UpdateService create(Settings settings, http.Client client) =>
      UpdateService(settings, client);

  static const _checkInterval = Duration(hours: 24);
  static const _requestTimeout = Duration(seconds: 8);
  static final Uri _latestReleaseUri = Uri.parse(
    'https://api.github.com/repos/ficshelf-app/ficshelf/releases/latest',
  );

  final Settings _settings;
  final http.Client _http;
  final String _currentVersion;
  final DateTime Function() _now;
  final bool _isAndroid;

  final ValueNotifier<AvailableUpdate?> availableUpdate = ValueNotifier(null);

  Future<void> checkIfDue() async {
    if (!_isAndroid) return;
    _syncFromCache();

    final lastChecked = _settings.lastUpdateCheckAt;
    final currentNow = _now().toUtc();
    if (lastChecked != null && currentNow.difference(lastChecked) < _checkInterval) {
      return;
    }

    try {
      final response = await _http
          .get(
            _latestReleaseUri,
            headers: {
              'Accept': 'application/vnd.github+json',
              'User-Agent': 'FicShelf/$_currentVersion',
            },
          )
          .timeout(_requestTimeout);
      if (response.statusCode != 200) return;

      final payload = jsonDecode(response.body);
      if (payload is! Map<String, dynamic>) return;

      final rawTag = payload['tag_name'];
      final htmlUrl = payload['html_url'];
      if (rawTag is! String || htmlUrl is! String) return;

      final version = _stripLeadingV(rawTag.trim());
      final url = htmlUrl.trim();
      if (version.isEmpty || url.isEmpty) return;

      await _settings.saveLastUpdateCheckAt(currentNow);
      await _settings.saveCachedAvailableRelease(version: version, url: url);
      _syncFromCache();
    } catch (_) {}
  }

  Future<void> dismiss() async {
    final current = availableUpdate.value;
    if (current == null) return;
    await _settings.saveDismissedUpdateVersion(current.version);
    availableUpdate.value = null;
  }

  void _syncFromCache() {
    if (!_isAndroid) {
      availableUpdate.value = null;
      return;
    }
    final cached = _settings.cachedAvailableRelease;
    if (cached == null ||
        !isNewerVersion(cached.version, _currentVersion) ||
        cached.version == _settings.dismissedUpdateVersion) {
      availableUpdate.value = null;
      return;
    }
    availableUpdate.value = cached;
  }

  static bool isNewerVersion(String candidate, String current) {
    final latest = _parseSemver(candidate);
    final installed = _parseSemver(current);
    if (latest == null || installed == null) return false;
    for (var i = 0; i < 3; i++) {
      if (latest[i] != installed[i]) return latest[i] > installed[i];
    }
    return false;
  }

  static String _stripLeadingV(String version) =>
      version.startsWith('v') || version.startsWith('V') ? version.substring(1) : version;

  static List<int>? _parseSemver(String raw) {
    final cleaned = _stripLeadingV(raw.trim()).split(RegExp('[-+]')).first;
    final parts = cleaned.split('.');
    if (parts.length < 2 || parts.length > 3) return null;
    final numbers = <int>[];
    for (final part in parts) {
      final parsed = int.tryParse(part);
      if (parsed == null || parsed < 0) return null;
      numbers.add(parsed);
    }
    while (numbers.length < 3) {
      numbers.add(0);
    }
    return numbers;
  }
}
