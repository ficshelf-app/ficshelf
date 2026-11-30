import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:ficfetch/ficfetch.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/database/fic_refresh_table.dart';
import 'package:ficshelf/core/domain/meta_fics_companion.dart';
import 'package:ficshelf/core/model/fic_status.dart';
import 'package:ficshelf/core/model/read_status.dart';
import 'package:ficshelf/core/network/dto/meta.dart';
import 'package:ficshelf/services/fic_refresh_service.dart';
import 'package:ficshelf/services/metadata_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import '../support/test_harness.dart';

class _FakeMetadata extends Fake implements MetadataService {
  final metas = <String, Meta>{};
  final errors = <String, Exception>{};
  final fetched = <String>[];
  final sources = <String, FicSource>{};
  final _inFlight = <Site, int>{};
  final maxInFlight = <Site, int>{};
  int maxOverall = 0;
  bool? lastRaceSources;
  void Function()? onFetch;

  @override
  Future<Meta> fetchFicMetadata(
    Uri uri, {
    void Function(FicSource source)? onSource,
    bool? raceSources,
    FicSource? source,
  }) async {
    final url = uri.toString();
    final site = normalizeUrl(url).site;
    fetched.add(url);
    lastRaceSources = raceSources;
    onFetch?.call();
    _inFlight[site] = (_inFlight[site] ?? 0) + 1;
    maxInFlight[site] = max(maxInFlight[site] ?? 0, _inFlight[site]!);
    maxOverall = max(maxOverall, _inFlight.values.fold(0, (a, b) => a + b));
    await Future<void>.delayed(Duration.zero);
    _inFlight[site] = _inFlight[site]! - 1;
    if (sources[url] case final source?) onSource?.call(source);
    if (errors[url] case final error?) throw error;
    return metas[url]!;
  }
}

const _ao3 = 'https://archiveofourown.org/works/';
const _ffn = 'https://www.fanfiction.net/s/';

Meta _meta(
  String source, {
  int chapters = 3,
  String? status = 'ongoing',
  int words = 1000,
  DateTime? updated,
}) => Meta(
  author: 'Author',
  source: source,
  tags: const ['Tag'],
  title: 'Title',
  words: words,
  chapters: chapters,
  status: status,
  description: '<p>Summary</p>',
  created: DateTime.utc(2025, 1, 1, 8),
  updated: updated ?? DateTime.utc(2026, 5, 1, 10),
);

void main() {
  late Database db;
  late _FakeMetadata metadata;
  late DateTime now;
  late List<Duration> sleeps;
  const prefs = SharedPreferencesAsync.new;

  FicRefreshService createService() => FicRefreshService(
    db.ficsDao,
    db.refreshDao,
    metadata,
    now: () => now,
    sleep: (duration) async {
      sleeps.add(duration);
      now = now.add(duration);
    },
    random: Random(1),
  );

  Future<RefreshFinished> runOnce({Duration budget = const Duration(minutes: 5)}) async =>
      await createService().run(budget: budget) as RefreshFinished;

  Future<Fic> seed(String source, {Meta? meta}) => db.ficsDao.createFic(
    (meta ?? _meta(source)).toFicsCompanion().copyWith(
      readStatus: const Value(.unread),
      modifiedAt: Value(DateTime.utc(2020)),
    ),
  );

  Future<Fic> ficOf(String id) => db.ficsDao.queryFic(id).getSingle();

  Future<FicRefreshState> stateOf(String id) =>
      (db.select(db.ficRefreshStates)..where((t) => t.ficId.equals(id))).getSingle();

  setUp(() {
    SharedPreferencesAsyncPlatform.instance = InMemorySharedPreferencesAsync.empty();
    db = createInMemoryDatabase();
    metadata = _FakeMetadata();
    now = DateTime(2026, 6, 1, 12);
    sleeps = [];
  });

  tearDown(() => db.close());

  test('writes new chapters and completion, reports them and never rewrites source', () async {
    final chapters = await seed('${_ao3}1');
    final completed = await seed('${_ffn}2');
    metadata
      ..metas['${_ao3}1'] = _meta('${_ao3}1/chapters/9', chapters: 5)
      ..metas['${_ffn}2'] = _meta('${_ffn}2', chapters: 4, status: 'complete');

    final report = await runOnce();

    expect(metadata.lastRaceSources, isFalse);
    expect(report.checked, 2);
    expect(
      report.updates,
      unorderedEquals([
        (
          ficId: chapters.id,
          title: 'Title',
          author: 'Author',
          kind: RefreshUpdate.newChapters,
          newChapters: 2,
        ),
        (
          ficId: completed.id,
          title: 'Title',
          author: 'Author',
          kind: RefreshUpdate.completed,
          newChapters: 1,
        ),
      ]),
    );
    final storedChapters = await ficOf(chapters.id);
    expect(storedChapters.chapters, 5);
    expect(storedChapters.source, '${_ao3}1');
    expect((await ficOf(completed.id)).status, FicStatus.complete);
    expect((await stateOf(chapters.id)).unseenUpdate, RefreshUpdate.newChapters);
    expect((await stateOf(completed.id)).unseenUpdate, RefreshUpdate.completed);
  });

  test('an unchanged fetch writes nothing, even with sub-second timestamps', () async {
    final fic = await seed('${_ao3}1');
    metadata.metas['${_ao3}1'] = _meta(
      '${_ao3}1',
      updated: DateTime.utc(2026, 5, 1, 10, 0, 0, 123),
    );

    final report = await runOnce();

    expect(report.updates, isEmpty);
    expect((await ficOf(fic.id)).modifiedAt, fic.modifiedAt);
    expect((await stateOf(fic.id)).unseenUpdate, isNull);
  });

  group('a fic imported from another source', () {
    const fixtures = 'packages/ficfetch/test/fixtures';

    Meta ongoing(FicMetadata m) => Meta.fromFicMetadata(
      FicMetadata(
        title: m.title,
        author: m.author,
        source: m.source,
        wordCount: m.wordCount,
        chapterCount: m.chapterCount,
        tags: m.tags,
        pairings: m.pairings,
        createdDate: m.createdDate,
        updatedDate: m.updatedDate,
        site: m.site,
        status: 'Ongoing',
        description: m.description,
      ),
    );

    Meta fichub(String file, String url, Site site) => ongoing(
      parseFichub(
        jsonDecode(File('$fixtures/$file').readAsStringSync()) as Map<String, dynamic>,
        canonicalUrl: url,
        site: site,
      ),
    );

    test('AO3 is rewritten once, then converges', () async {
      const url = '${_ao3}16957743';
      final fic = await seed(url, meta: fichub('fichub_ao3.json', url, Site.ao3));
      metadata.metas[url] = ongoing(
        parseAo3(File('$fixtures/ao3_16957743.html').readAsStringSync(), url),
      );

      await runOnce();
      final afterFirst = await ficOf(fic.id);
      now = now.add(const Duration(hours: 21));
      await runOnce();

      expect(afterFirst.modifiedAt, isNot(fic.modifiedAt));
      expect((await ficOf(fic.id)).modifiedAt, afterFirst.modifiedAt);
    });

    test('FFN is not rewritten when a scrape follows FicHub', () async {
      const url = '${_ffn}5782108';
      final fic = await seed(url, meta: fichub('fichub_ffn.json', url, Site.ffn));
      metadata.metas[url] = ongoing(
        parseFfn(File('$fixtures/ffn_5782108.html').readAsStringSync(), url),
      );

      await runOnce();

      expect((await ficOf(fic.id)).modifiedAt, fic.modifiedAt);
    });
  });

  test('other field changes are written silently', () async {
    final fic = await seed('${_ao3}1');
    metadata.metas['${_ao3}1'] = _meta('${_ao3}1', words: 2000);

    final report = await runOnce();

    final stored = await ficOf(fic.id);
    expect(stored.words, 2000);
    expect(stored.modifiedAt, isNot(fic.modifiedAt));
    expect(report.updates, isEmpty);
    expect((await stateOf(fic.id)).unseenUpdate, isNull);
  });

  test('silent changes are written together after the last check', () async {
    final first = await seed('${_ao3}1');
    final second = await seed('${_ffn}2');
    final chapters = await seed('${_ao3}3');
    metadata
      ..metas['${_ao3}1'] = _meta('${_ao3}1', words: 2000)
      ..metas['${_ffn}2'] = _meta('${_ffn}2', words: 3000)
      ..metas['${_ao3}3'] = _meta('${_ao3}3', chapters: 5);
    var notifications = 0;
    final subscription = db
        .tableUpdates(TableUpdateQuery.onTable(db.fics))
        .listen((_) => notifications++);

    await runOnce();
    await pumpEventQueue();
    await subscription.cancel();

    expect(notifications, 2);
    expect((await ficOf(first.id)).words, 2000);
    expect((await ficOf(second.id)).words, 3000);
    expect((await ficOf(chapters.id)).chapters, 5);
  });

  test('a missing or unknown status keeps the stored one', () async {
    final missing = await seed('${_ao3}1');
    final unknown = await seed('${_ffn}2');
    metadata
      ..metas['${_ao3}1'] = _meta('${_ao3}1', status: null)
      ..metas['${_ffn}2'] = _meta('${_ffn}2', status: 'hiatus');

    final report = await runOnce();

    expect(report.updates, isEmpty);
    expect((await ficOf(missing.id)).status, FicStatus.ongoing);
    expect((await ficOf(unknown.id)).status, FicStatus.ongoing);
  });

  test('new chapters move a finished fic back to reading', () async {
    final updated = await seed('${_ao3}1');
    final unchanged = await seed('${_ffn}2');
    for (final fic in [updated, unchanged]) {
      await db.ficsDao.updateReadStatus(
        fic.id,
        .finished,
        finishedAt: DateTime.utc(2026, 5, 20),
        readChapter: 3,
      );
    }
    metadata
      ..metas['${_ao3}1'] = _meta('${_ao3}1', chapters: 4, status: 'complete')
      ..metas['${_ffn}2'] = _meta('${_ffn}2');

    await runOnce();

    final reopened = await ficOf(updated.id);
    expect(reopened.readStatus, ReadStatus.reading);
    expect(reopened.finishedAt, isNull);
    expect(reopened.readChapter, 3);
    final stillFinished = await ficOf(unchanged.id);
    expect(stillFinished.readStatus, ReadStatus.finished);
    expect(stillFinished.finishedAt, isNotNull);
  });

  test('fewer chapters is treated as stale and not written', () async {
    final fic = await seed('${_ao3}1');
    metadata.metas['${_ao3}1'] = _meta('${_ao3}1', chapters: 2, status: 'complete');

    final report = await runOnce();

    final stored = await ficOf(fic.id);
    expect(stored.chapters, 3);
    expect(stored.modifiedAt, fic.modifiedAt);
    expect(report.updates, isEmpty);
    final state = await stateOf(fic.id);
    expect(state.lastError, 'stale');
    expect(state.consecutiveFailures, 0);
  });

  group('backoff', () {
    Future<FicRefreshState> runAndReadState(String id) async {
      await runOnce();
      return await stateOf(id);
    }

    test('success schedules the next check in 20 hours', () async {
      final fic = await seed('${_ao3}1');
      metadata.metas['${_ao3}1'] = _meta('${_ao3}1');

      final state = await runAndReadState(fic.id);

      expect(state.nextCheckAt, now.add(const Duration(hours: 20)));
      expect(state.consecutiveFailures, 0);
      expect(state.lastError, isNull);
    });

    test('failures double the delay up to seven days', () async {
      final fic = await seed('${_ao3}1');
      metadata.errors['${_ao3}1'] = const FetchException('boom', statusCode: 500);

      for (final (failures, days) in [(1, 1), (2, 2), (3, 4), (4, 7), (5, 7)]) {
        final checkedAt = now;
        final state = await runAndReadState(fic.id);
        expect(state.consecutiveFailures, failures);
        expect(state.nextCheckAt, checkedAt.add(Duration(days: days)));
        expect(state.lastError, 'http500');
        now = state.nextCheckAt!;
      }
    });

    test('a failure without a response retries in an hour and does not count', () async {
      final fic = await seed('${_ao3}1');
      metadata.errors['${_ao3}1'] = const FetchException('timeout');

      for (var i = 0; i < 3; i++) {
        final checkedAt = now;
        final state = await runAndReadState(fic.id);
        expect(state.consecutiveFailures, 0);
        expect(state.nextCheckAt, checkedAt.add(const Duration(hours: 1)));
        expect(state.lastError, 'fetch');
        now = state.nextCheckAt!;
      }
    });

    test('a failure without a response stops its lane but not the others', () async {
      await seed('${_ao3}1');
      final untouched = await seed('${_ao3}2');
      await seed('${_ffn}1');
      metadata
        ..errors['${_ao3}1'] = const FetchException('timeout')
        ..metas['${_ffn}1'] = _meta('${_ffn}1');

      final report = await runOnce();

      expect(metadata.fetched, unorderedEquals(['${_ao3}1', '${_ffn}1']));
      expect(report.failed, 1);
      expect(
        await (db.select(db.ficRefreshStates)..where((t) => t.ficId.equals(untouched.id))).get(),
        isEmpty,
      );
    });

    test('three not-found results in a row stop checking', () async {
      final fic = await seed('${_ao3}1');
      metadata.errors['${_ao3}1'] = const StoryNotFoundException('gone');

      late FicRefreshState state;
      for (var i = 0; i < 3; i++) {
        state = await runAndReadState(fic.id);
        if (i < 2) now = state.nextCheckAt!;
      }

      expect(state.consecutiveFailures, 3);
      expect(state.lastError, 'notFound');
      expect(state.nextCheckAt, now.add(const Duration(days: 3650)));
    });

    test('auth required parks the fic until the next login', () async {
      final fic = await seed('${_ao3}1');
      await db.refreshDao.recordCheck(
        fic.id,
        checkedAt: now,
        nextCheckAt: now,
        consecutiveFailures: 2,
      );
      metadata.errors['${_ao3}1'] = const AuthRequiredException('login');

      final state = await runAndReadState(fic.id);

      expect(state.consecutiveFailures, 2);
      expect(state.lastError, 'authRequired');
      expect(state.nextCheckAt, now.add(const Duration(days: 3650)));
      await db.refreshDao.resumeAuthRequired();
      expect((await stateOf(fic.id)).nextCheckAt, isNull);
    });
  });

  test('a blocking status cools the site down while other lanes continue', () async {
    final blocked = await seed('${_ao3}1');
    await seed('${_ao3}2');
    for (final url in ['${_ao3}2', '${_ffn}1', '${_ffn}2']) {
      metadata.metas[url] = _meta(url);
    }
    for (final url in ['${_ffn}1', '${_ffn}2']) {
      await seed(url);
    }
    metadata.errors['${_ao3}1'] = const FetchException('teapot', statusCode: 418);
    final start = now;

    final first = await runOnce();

    expect(metadata.fetched, isNot(contains('${_ao3}2')));
    expect(metadata.fetched, containsAll(['${_ffn}1', '${_ffn}2']));
    expect(first.cooledDown, {Site.ao3});
    expect(first.failed, 0);
    final cooldownEnd = start.add(const Duration(hours: 24));
    expect(await prefs().getInt('refreshCooldown.ao3'), cooldownEnd.millisecondsSinceEpoch);
    final state = await stateOf(blocked.id);
    expect(state.nextCheckAt, cooldownEnd);
    expect(state.consecutiveFailures, 0);

    metadata.fetched.clear();
    now = start.add(const Duration(hours: 1));
    final second = await runOnce();

    expect(metadata.fetched, isEmpty);
    expect(second.cooledDown, {Site.ao3});
  });

  test('a FicHub refusal fails the fic without cooling its site down', () async {
    final refused = await seed('${_ao3}1');
    await seed('${_ao3}2');
    metadata
      ..errors['${_ao3}1'] = const FetchException('busy', statusCode: 429, site: 'FicHub')
      ..metas['${_ao3}2'] = _meta('${_ao3}2');

    final report = await runOnce();

    expect(metadata.fetched, contains('${_ao3}2'));
    expect(report.cooledDown, isEmpty);
    expect(report.failed, 1);
    expect(await prefs().getInt('refreshCooldown.ao3'), isNull);
    expect((await stateOf(refused.id)).lastError, 'http429');
  });

  test('a lane stops once the budget is spent', () async {
    for (var i = 1; i <= 4; i++) {
      await seed('$_ao3$i');
      metadata.metas['$_ao3$i'] = _meta('$_ao3$i');
    }
    metadata.onFetch = () => now = now.add(const Duration(minutes: 1));

    final report = await runOnce(budget: const Duration(seconds: 90));

    expect(report.checked, 2);
    expect(metadata.fetched, ['${_ao3}1', '${_ao3}2']);
  });

  group('forced run', () {
    Future<Fic> seedScheduled(String url, {String? lastError, int failures = 0}) async {
      final fic = await seed(url);
      metadata.metas[url] = _meta(url);
      await db.refreshDao.recordCheck(
        fic.id,
        checkedAt: now.subtract(const Duration(days: 1)),
        nextCheckAt: now.add(const Duration(days: 2)),
        consecutiveFailures: failures,
        lastError: lastError,
      );
      return fic;
    }

    Future<RefreshFinished> runForced() async =>
        await createService().run(budget: const Duration(hours: 1), force: true) as RefreshFinished;

    test('checks fics that are not due, retrying backoff but not parked ones', () async {
      await seedScheduled('${_ao3}1');
      await seedScheduled('${_ao3}2', lastError: 'fetch', failures: 2);
      await seedScheduled('${_ao3}3', lastError: 'notFound', failures: 1);
      await seedScheduled('${_ao3}4', lastError: 'authRequired');

      final scheduled = await runOnce();
      final forced = await runForced();

      expect(scheduled.checked, 0);
      expect(forced.checked, 2);
      expect(metadata.fetched, ['${_ao3}1', '${_ao3}2']);
      expect(await db.refreshDao.countDue(now), 0);
    });

    test('still honours an active site cooldown', () async {
      await seedScheduled('${_ao3}1');
      await seedScheduled('${_ffn}1');
      await prefs().setInt(
        'refreshCooldown.ao3',
        now.add(const Duration(hours: 5)).millisecondsSinceEpoch,
      );

      final forced = await runForced();

      expect(metadata.fetched, ['${_ffn}1']);
      expect(forced.cooledDown, {Site.ao3});
    });

    test('joins a run in progress and continues with the fics it has not checked', () async {
      await seedScheduled('${_ao3}1');
      for (final url in ['${_ao3}2', '${_ao3}3']) {
        await seed(url);
        metadata.metas[url] = _meta(url);
      }
      final service = createService();
      final values = <RefreshProgress?>[];
      service.progress.addListener(() => values.add(service.progress.value));

      final catchUp = service.run(budget: const Duration(minutes: 1), maxFics: 1);
      final forced = await service.run(budget: const Duration(hours: 1), force: true);

      expect(await catchUp, isA<RefreshFinished>());
      expect(forced, isA<RefreshFinished>().having((r) => r.checked, 'checked', 3));
      expect(metadata.fetched.toSet(), hasLength(3));
      expect(metadata.fetched, hasLength(3));
      expect(values, [
        (checked: 0, total: 1),
        (checked: 1, total: 1),
        (checked: 1, total: 3),
        (checked: 2, total: 3),
        (checked: 3, total: 3),
        null,
      ]);
    });

    test('a second forced run re-checks the same fics', () async {
      await seedScheduled('${_ao3}1');

      await runForced();
      now = now.add(const Duration(minutes: 5));
      final second = await runForced();

      expect(second.checked, 1);
      expect(metadata.fetched, hasLength(2));
    });
  });

  test('lanes run in parallel across sites and serially within a site', () async {
    for (var i = 1; i <= 3; i++) {
      for (final url in ['$_ao3$i', '$_ffn$i']) {
        await seed(url);
        metadata.metas[url] = _meta(url);
      }
    }

    final report = await runOnce();

    expect(report.checked, 6);
    expect(metadata.maxInFlight, {Site.ao3: 1, Site.ffn: 1});
    expect(metadata.maxOverall, 2);
    expect(sleeps, hasLength(4));
    expect(
      sleeps,
      everyElement(
        predicate<Duration>(
          (d) => d >= const Duration(seconds: 5) && d <= const Duration(seconds: 8),
        ),
      ),
    );
  });

  group('pause between checks', () {
    Future<int> pauseAfterFirstCheck({FicSource? source, bool fails = false}) async {
      for (final url in ['${_ffn}1', '${_ffn}2']) {
        await seed(url);
        metadata.metas[url] = _meta(url);
      }
      if (source != null) metadata.sources['${_ffn}1'] = source;
      if (fails) metadata.errors['${_ffn}1'] = const ParseException('boom');
      await runOnce();
      return sleeps.single.inMilliseconds;
    }

    test('is short after a check answered by the FFN app API', () async {
      final pause = await pauseAfterFirstCheck(source: .ffnApp);

      expect(pause, inInclusiveRange(1000, 2000));
    });

    test('stays long after a check answered by another source', () async {
      final pause = await pauseAfterFirstCheck(source: .fichub);

      expect(pause, inInclusiveRange(5000, 8000));
    });

    test('stays long after a failed check', () async {
      final pause = await pauseAfterFirstCheck(source: .ffnApp, fails: true);

      expect(pause, inInclusiveRange(5000, 8000));
    });
  });

  test('publishes progress for each checked fic, then clears it', () async {
    for (var i = 1; i <= 3; i++) {
      await seed('$_ao3$i');
      metadata.metas['$_ao3$i'] = _meta('$_ao3$i');
    }
    final service = createService();
    final values = <RefreshProgress?>[];
    service.progress.addListener(() => values.add(service.progress.value));

    await service.run(budget: const Duration(minutes: 5));

    expect(values, [
      (checked: 0, total: 3),
      (checked: 1, total: 3),
      (checked: 2, total: 3),
      (checked: 3, total: 3),
      null,
    ]);
  });

  test('overlapping runs are skipped while a lease is held', () async {
    await seed('${_ao3}1');
    metadata.metas['${_ao3}1'] = _meta('${_ao3}1');
    final service = createService();

    final first = service.run(budget: const Duration(minutes: 1));
    final second = await service.run(budget: const Duration(minutes: 1));

    expect(second, isA<RefreshSkipped>());
    expect(await first, isA<RefreshFinished>());
    expect(await prefs().getInt('refreshLeaseUntil'), isNull);

    await prefs().setInt(
      'refreshLeaseUntil',
      now.add(const Duration(minutes: 1)).millisecondsSinceEpoch,
    );
    expect(await createService().run(budget: const Duration(minutes: 1)), isA<RefreshSkipped>());
  });
}
