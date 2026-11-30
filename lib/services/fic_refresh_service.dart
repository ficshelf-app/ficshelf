import 'dart:math';

import 'package:drift/drift.dart';
import 'package:ficfetch/ficfetch.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/database/fic_refresh_table.dart';
import 'package:ficshelf/core/database/fics_dao.dart';
import 'package:ficshelf/core/database/refresh_dao.dart';
import 'package:ficshelf/core/domain/meta_fics_companion.dart';
import 'package:ficshelf/core/model/fic_status.dart';
import 'package:ficshelf/core/network/dto/meta.dart';
import 'package:ficshelf/services/metadata_service.dart';
import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';

typedef FicUpdate = ({
  String ficId,
  String title,
  String author,
  RefreshUpdate kind,
  int newChapters,
});

sealed class RefreshReport {
  const new();
}

final class RefreshSkipped extends RefreshReport {
  const new();
}

final class RefreshFinished extends RefreshReport {
  const new({
    required this.updates,
    required this.checked,
    required this.failed,
    required this.cooledDown,
  });
  final List<FicUpdate> updates;
  final int checked;
  final int failed;
  final Set<Site> cooledDown;
}

typedef RefreshProgress = ({int checked, int total});

typedef RefreshStatus = ({DateTime? lastSweepAt, int lastUpdates, Map<Site, DateTime> pausedUntil});

typedef _Joined = ({RefreshFinished report, DateTime since});

typedef PauseRange = ({Duration min, Duration max});

const PauseRange _defaultPause = (min: Duration(seconds: 5), max: Duration(seconds: 8));
const PauseRange _appPause = (min: Duration(seconds: 1), max: Duration(seconds: 2));
const _sitePause = <Site, PauseRange>{
  Site.ao3: _defaultPause,
  Site.ffn: _defaultPause,
  Site.siye: _defaultPause,
};

const _successInterval = Duration(hours: 20);
const _transientRetry = Duration(hours: 1);
const _maxBackoffDays = 7;
const _parked = Duration(days: 3650);
const _leaseSlack = Duration(minutes: 1);
const _notFoundLimit = 3;
const _leaseKey = 'refreshLeaseUntil';
const _lastSweepKey = 'refreshLastSweepAt';
const _lastUpdatesKey = 'refreshLastUpdates';

@singleton
class FicRefreshService {
  new(
    this._ficsDao,
    this._refreshDao,
    this._metadata, {
    DateTime Function()? now,
    Future<void> Function(Duration)? sleep,
    Random? random,
  }) : _now = now ?? DateTime.now,
       _sleep = sleep ?? Future<void>.delayed,
       _random = random ?? Random();

  @factoryMethod
  static FicRefreshService create(
    FicsDao ficsDao,
    RefreshDao refreshDao,
    MetadataService metadata,
  ) => FicRefreshService(ficsDao, refreshDao, metadata);

  final FicsDao _ficsDao;
  final RefreshDao _refreshDao;
  final MetadataService _metadata;
  final DateTime Function() _now;
  final Future<void> Function(Duration) _sleep;
  final Random _random;
  late final _prefs = SharedPreferencesAsync();
  final _progress = ValueNotifier<RefreshProgress?>(null);
  ({DateTime start, Future<RefreshReport> report})? _active;
  var _isJoining = false;

  ValueListenable<RefreshProgress?> get progress => _progress;

  Future<RefreshStatus> readStatus() async {
    final lastSweepAt = await _prefs.getInt(_lastSweepKey);
    return (
      lastSweepAt: lastSweepAt == null ? null : DateTime.fromMillisecondsSinceEpoch(lastSweepAt),
      lastUpdates: await _prefs.getInt(_lastUpdatesKey) ?? 0,
      pausedUntil: {for (final site in Site.values) site: ?await _coolingDownUntil(site)},
    );
  }

  Future<RefreshReport> run({required Duration budget, int? maxFics, bool force = false}) async {
    final joined = force && _active != null ? await _joinActive() : null;
    if (_active != null) return _skipped();
    final start = _now();
    final report = _lockedRun(start, budget, maxFics, force, joined);
    _active = (start: start, report: report);
    return await report;
  }

  Future<_Joined?> _joinActive() async {
    final active = _active!;
    _log('joining the run in progress');
    _isJoining = true;
    try {
      final report = await active.report.then<RefreshReport?>(
        (report) => report,
        onError: (_) => null,
      );
      return report is RefreshFinished ? (report: report, since: active.start) : null;
    } finally {
      _isJoining = false;
    }
  }

  Future<RefreshReport> _lockedRun(
    DateTime start,
    Duration budget,
    int? maxFics,
    bool force,
    _Joined? joined,
  ) async {
    try {
      final leaseUntil = await _prefs.getInt(_leaseKey);
      if (leaseUntil != null && leaseUntil > start.millisecondsSinceEpoch) return _skipped();

      await _prefs.setInt(_leaseKey, start.add(budget + _leaseSlack).millisecondsSinceEpoch);
      try {
        return await _sweep(start.add(budget), maxFics, force, joined);
      } finally {
        await _prefs.remove(_leaseKey);
      }
    } finally {
      _active = null;
      if (!_isJoining) _progress.value = null;
    }
  }

  RefreshReport _skipped() {
    _log('skipped: another run holds the lease');
    return const RefreshSkipped();
  }

  Future<RefreshReport> _sweep(DateTime deadline, int? maxFics, bool force, _Joined? joined) async {
    final due = force
        ? await _refreshDao.checkableOngoingFics(checkedBefore: joined?.since)
        : await _refreshDao.dueOngoingFics(_now(), limit: maxFics);
    final tally = _Tally(_progress, due.length, joined?.report);
    final lanes = <Site, List<DueFic>>{};
    for (final entry in due) {
      try {
        lanes.putIfAbsent(normalizeUrl(entry.fic.source!).site, () => []).add(entry);
      } on UnsupportedUrlException catch (error) {
        await _recordFailure('unsupported ${entry.fic.id}', entry, error, _now(), tally);
      }
    }
    _log(
      'start: ${due.length} due, '
      '${[for (final MapEntry(:key, :value) in lanes.entries) '${key.name}=${value.length}']}',
    );

    try {
      await Future.wait([
        for (final MapEntry(key: site, value: fics) in lanes.entries)
          _runLane(site, fics, deadline, tally),
      ]);
    } finally {
      await _ficsDao.updateFics(tally.silentChanges);
    }

    _log(
      'done: checked ${tally.checked}, failed ${tally.failed}, updated ${tally.updates.length}, '
      'cooling down ${tally.cooledDown.map((site) => site.name)}',
    );
    await _prefs.setInt(_lastSweepKey, _now().millisecondsSinceEpoch);
    await _prefs.setInt(_lastUpdatesKey, tally.updates.length);
    return RefreshFinished(
      updates: tally.updates,
      checked: tally.checked,
      failed: tally.failed,
      cooledDown: tally.cooledDown,
    );
  }

  Future<void> _runLane(Site site, List<DueFic> fics, DateTime deadline, _Tally tally) async {
    var answeredByApp = false;
    for (final (index, due) in fics.indexed) {
      final remaining = fics.length - index;
      if (await _coolingDownUntil(site) case final until?) {
        tally.cooledDown.add(site);
        _log('${site.name} lane: cooling down until $until, skipping $remaining');
        return;
      }
      final pause = index == 0 ? Duration.zero : _pause(site, answeredByApp);
      if (!_now().add(pause).isBefore(deadline)) {
        _log('${site.name} lane: out of budget, skipping $remaining');
        return;
      }
      if (index > 0) await _sleep(pause);
      final (:proceed, answeredByApp: viaApp) = await _check(site, due, tally);
      if (!proceed) {
        _log('${site.name} lane: stopped, skipping ${remaining - 1}');
        return;
      }
      answeredByApp = viaApp;
    }
  }

  Future<({bool proceed, bool answeredByApp})> _check(Site site, DueFic due, _Tally tally) async {
    final tag = '${site.name} ${due.fic.id}';
    final now = _now();
    _log('$tag: checking');
    try {
      FicSource? source;
      final meta = await _metadata.fetchFicMetadata(
        Uri.parse(due.fic.source!),
        raceSources: false,
        onSource: (answered) => source = answered,
      );
      await _applyFetched(tag, due.fic, meta, now, tally);
      return (proceed: true, answeredByApp: source == .ffnApp);
    } catch (error) {
      if (error case FetchException(statusCode: final status?, site: != 'FicHub')
          when _blocksSite(status)) {
        await _coolDown(tag, site, due, status, now, tally);
        return (proceed: false, answeredByApp: false);
      }
      await _recordFailure(tag, due, error, now, tally);
      return (proceed: !_isTransient(error), answeredByApp: false);
    }
  }

  Future<void> _applyFetched(String tag, Fic stored, Meta meta, DateTime now, _Tally tally) async {
    final hasKnownStatus = FicStatus.values.any((status) => status.value == meta.status);
    final fetchedChanges = meta.toFicsCompanion().copyWith(
      id: Value(stored.id),
      source: const Value.absent(),
      status: hasKnownStatus ? null : const Value.absent(),
    );
    final fetched = stored.copyWithCompanion(fetchedChanges);
    final addedChapters = (fetched.chapters ?? 0) - (stored.chapters ?? 0);
    final isStale = addedChapters < 0;
    final reopensFinished = addedChapters > 0 && stored.readStatus == .finished;
    final changes = reopensFinished
        ? fetchedChanges.copyWith(readStatus: const Value(.reading), finishedAt: const Value(null))
        : fetchedChanges;
    final kind = switch ((stored.status, fetched.status)) {
      _ when isStale => null,
      (.ongoing, .complete) => RefreshUpdate.completed,
      _ when addedChapters > 0 => RefreshUpdate.newChapters,
      _ => null,
    };
    final changedFields = isStale ? const <String>[] : _changedFields(stored, fetched);
    final isChanged = changedFields.isNotEmpty;

    if (isChanged) {
      if (kind == null) {
        tally.silentChanges.add(changes);
      } else {
        await _ficsDao.updateFic(changes);
      }
    }
    await _refreshDao.recordCheck(
      stored.id,
      checkedAt: now,
      nextCheckAt: now.add(_successInterval),
      consecutiveFailures: 0,
      lastError: isStale ? 'stale' : null,
      unseenUpdate: kind,
    );
    tally.markChecked();
    if (kind != null) {
      tally.updates.add((
        ficId: stored.id,
        title: fetched.title,
        author: fetched.author,
        kind: kind,
        newChapters: addedChapters,
      ));
    }
    final result = switch ((isStale, isChanged, kind)) {
      (true, _, _) => 'stale (${fetched.chapters} < ${stored.chapters} chapters)',
      (_, _, final kind?) => '${kind.name} (+$addedChapters chapters) $changedFields',
      (_, true, null) => 'updated silently $changedFields',
      _ => 'unchanged',
    };
    _log('$tag: $result');
  }

  Future<void> _coolDown(
    String tag,
    Site site,
    DueFic due,
    int status,
    DateTime now,
    _Tally tally,
  ) async {
    final until = now.add(Duration(hours: status == 418 ? 24 : 2));
    await _prefs.setInt(_cooldownKey(site), until.millisecondsSinceEpoch);
    await _refreshDao.recordCheck(
      due.fic.id,
      checkedAt: now,
      nextCheckAt: until,
      consecutiveFailures: due.state?.consecutiveFailures ?? 0,
      lastError: 'http$status',
    );
    tally.markChecked();
    tally.cooledDown.add(site);
    _log('$tag: HTTP $status, ${site.name} cooling down until $until');
  }

  Future<void> _recordFailure(
    String tag,
    DueFic due,
    Object error,
    DateTime now,
    _Tally tally,
  ) async {
    final failures = due.state?.consecutiveFailures ?? 0;
    final notFoundStreak = (due.state?.lastError == notFoundError ? failures : 0) + 1;
    final (nextCheckAt, consecutiveFailures, code) = switch (error) {
      AuthRequiredException() => (now.add(_parked), failures, authRequiredError),
      StoryNotFoundException() when notFoundStreak >= _notFoundLimit => (
        now.add(_parked),
        notFoundStreak,
        notFoundError,
      ),
      StoryNotFoundException() => (
        now.add(_backoff(notFoundStreak)),
        notFoundStreak,
        notFoundError,
      ),
      UnsupportedUrlException() => (
        now.add(const Duration(days: _maxBackoffDays)),
        failures + 1,
        'unsupportedUrl',
      ),
      _ when _isTransient(error) => (now.add(_transientRetry), failures, _errorCode(error)),
      _ => (now.add(_backoff(failures + 1)), failures + 1, _errorCode(error)),
    };
    await _refreshDao.recordCheck(
      due.fic.id,
      checkedAt: now,
      nextCheckAt: nextCheckAt,
      consecutiveFailures: consecutiveFailures,
      lastError: code,
    );
    tally.markChecked();
    tally.failed++;
    _log('$tag: failed ($code) $error; next check $nextCheckAt');
  }

  Future<DateTime?> _coolingDownUntil(Site site) async {
    final until = await _prefs.getInt(_cooldownKey(site));
    if (until == null || until <= _now().millisecondsSinceEpoch) return null;
    return DateTime.fromMillisecondsSinceEpoch(until);
  }

  Duration _pause(Site site, bool answeredByApp) {
    final (:min, :max) = answeredByApp ? _appPause : _sitePause[site]!;
    return min + Duration(milliseconds: _random.nextInt((max - min).inMilliseconds + 1));
  }
}

class _Tally {
  new(this._progress, int remaining, RefreshFinished? previous)
    : checked = previous?.checked ?? 0,
      failed = previous?.failed ?? 0,
      updates = [...?previous?.updates],
      cooledDown = {...?previous?.cooledDown},
      _total = (previous?.checked ?? 0) + remaining {
    _publish();
  }

  final ValueNotifier<RefreshProgress?> _progress;
  final int _total;
  final List<FicUpdate> updates;
  final Set<Site> cooledDown;
  final silentChanges = <FicsCompanion>[];
  int checked;
  int failed;

  void markChecked() {
    checked++;
    _publish();
  }

  void _publish() => _progress.value = (checked: checked, total: _total);
}

String _cooldownKey(Site site) => 'refreshCooldown.${site.name}';

bool _blocksSite(int status) => switch (status) {
  403 || 418 || 429 || 503 || (>= 520 && <= 529) => true,
  _ => false,
};

Duration _backoff(int failures) => Duration(days: min(1 << min(failures - 1, 3), _maxBackoffDays));

bool _isTransient(Object error) =>
    error is FetchException && error.statusCode == null && !error.declined;

String _errorCode(Object error) => switch (error) {
  FetchException(:final statusCode?) => 'http$statusCode',
  FetchException() => 'fetch',
  ParseException() => 'parse',
  _ => 'unexpected',
};

List<String> _changedFields(Fic stored, Fic fetched) => [
  if (fetched.title != stored.title) 'title',
  if (fetched.author != stored.author) 'author',
  if (fetched.words != stored.words) 'words',
  if (fetched.chapters != stored.chapters) 'chapters',
  if (fetched.status != stored.status) 'status',
  if (fetched.description != stored.description) 'description',
  if (fetched.tags != stored.tags) 'tags',
  if (fetched.pairings != stored.pairings) 'pairings',
  if (!_sameSecond(fetched.createdAt, stored.createdAt)) 'createdAt',
  if (!_sameSecond(fetched.updatedAt, stored.updatedAt)) 'updatedAt',
];

bool _sameSecond(DateTime? a, DateTime? b) => a == null || b == null
    ? a == b
    : a.millisecondsSinceEpoch ~/ 1000 == b.millisecondsSinceEpoch ~/ 1000;

void _log(String message) => debugPrint('[refresh] $message');
