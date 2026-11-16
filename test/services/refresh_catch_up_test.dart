import 'package:ficshelf/core/database/fic_refresh_table.dart';
import 'package:ficshelf/core/database/refresh_dao.dart';
import 'package:ficshelf/core/utils/error_reporter.dart';
import 'package:ficshelf/core/utils/settings.dart';
import 'package:ficshelf/services/fic_refresh_service.dart';
import 'package:ficshelf/services/refresh_catch_up.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/test_harness.dart';

class _FakeRefreshDao extends Fake implements RefreshDao {
  int due = 1;

  @override
  Future<int> countDue(DateTime now) async => due;
}

class _FakeRefreshService extends Fake implements FicRefreshService {
  final budgets = <Duration>[];

  @override
  Future<RefreshReport> run({required Duration budget, int? maxFics}) async {
    budgets.add(budget);
    return const RefreshFinished(
      updates: [
        (ficId: 'f1', title: 'Title', author: 'A', kind: RefreshUpdate.newChapters, newChapters: 2),
      ],
      checked: 1,
      failed: 0,
      cooledDown: {},
    );
  }
}

void main() {
  late Settings settings;
  late _FakeRefreshDao dao;
  late _FakeRefreshService service;
  late DateTime now;
  late RefreshCatchUp catchUp;

  setUp(() {
    settings = Settings(
      localAuth: TestLocalAuthentication(false),
      secureStore: TestSecureSettingsStore(),
    );
    settings.checkOngoingFics.value = true;
    dao = _FakeRefreshDao();
    service = _FakeRefreshService();
    now = DateTime(2026, 11, 15, 9);
    catchUp = RefreshCatchUp(settings, dao, service, ErrorReporter(), now: () => now);
  });

  test('runs a one-minute check and returns its updates', () async {
    final updates = await catchUp.run();

    expect(updates.single.ficId, 'f1');
    expect(service.budgets, [const Duration(seconds: 60)]);
  });

  test('does nothing while the opt-in is off', () async {
    settings.checkOngoingFics.value = false;

    expect(await catchUp.run(), isEmpty);
    expect(service.budgets, isEmpty);
  });

  test('does nothing when no fics are due', () async {
    dao.due = 0;

    expect(await catchUp.run(), isEmpty);
    expect(service.budgets, isEmpty);
  });

  test('waits 15 minutes between runs', () async {
    await catchUp.run();
    now = now.add(const Duration(minutes: 14));
    await catchUp.run();
    expect(service.budgets, hasLength(1));

    now = now.add(const Duration(minutes: 1));
    await catchUp.run();
    expect(service.budgets, hasLength(2));
  });
}
