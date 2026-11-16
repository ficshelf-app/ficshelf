import 'package:drift/drift.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/database/fic_refresh_table.dart';
import 'package:ficshelf/core/database/fics_table.dart';
import 'package:ficshelf/core/network/dto/fic_status.dart';
import 'package:flutter/foundation.dart' show mapEquals;
import 'package:injectable/injectable.dart';

part 'refresh_dao.g.dart';

typedef DueFic = ({Fic fic, FicRefreshState? state});
typedef UnseenUpdateFic = ({Fic fic, RefreshUpdate update});

const authRequiredError = 'authRequired';
const notFoundError = 'notFound';

@singleton
@DriftAccessor(tables: [Fics, FicRefreshStates])
class RefreshDao extends DatabaseAccessor<Database> with _$RefreshDaoMixin {
  new(super.attachedDatabase);

  Future<List<DueFic>> dueOngoingFics(DateTime now, {int? limit}) {
    final query = select(fics).join([_stateJoin])
      ..where(_isDue(now))
      ..orderBy([OrderingTerm.asc(ficRefreshStates.nextCheckAt, nulls: .first)]);
    if (limit != null) {
      query.limit(limit);
    }
    return query
        .map((row) => (fic: row.readTable(fics), state: row.readTableOrNull(ficRefreshStates)))
        .get();
  }

  Future<List<DueFic>> checkableOngoingFics({DateTime? checkedBefore}) {
    final query = select(fics).join([_stateJoin])
      ..where(
        _isCheckable &
            (ficRefreshStates.lastError.isNull() |
                ficRefreshStates.lastError.isNotIn([authRequiredError, notFoundError])) &
            (checkedBefore == null
                ? const Constant(true)
                : ficRefreshStates.lastCheckedAt.isNull() |
                      ficRefreshStates.lastCheckedAt.isSmallerThanValue(checkedBefore)),
      )
      ..orderBy([OrderingTerm.asc(ficRefreshStates.lastCheckedAt, nulls: .first)]);
    return query
        .map((row) => (fic: row.readTable(fics), state: row.readTableOrNull(ficRefreshStates)))
        .get();
  }

  Future<int> countDue(DateTime now) {
    final count = countAll();
    final query = selectOnly(fics).join([_stateJoin])
      ..addColumns([count])
      ..where(_isDue(now));
    return query.map((row) => row.read(count)!).getSingle();
  }

  Future<void> recordCheck(
    String ficId, {
    required DateTime checkedAt,
    required DateTime nextCheckAt,
    required int consecutiveFailures,
    String? lastError,
    RefreshUpdate? unseenUpdate,
  }) {
    return transaction(() async {
      final stored = await (select(
        ficRefreshStates,
      )..where((t) => t.ficId.equals(ficId))).getSingleOrNull();
      final merged = switch ((stored?.unseenUpdate, unseenUpdate)) {
        (.completed, _) || (_, .completed) => RefreshUpdate.completed,
        (final previous, final incoming) => incoming ?? previous,
      };
      await into(ficRefreshStates).insertOnConflictUpdate(
        FicRefreshStateCompanion.insert(
          ficId: ficId,
          lastCheckedAt: Value(checkedAt),
          nextCheckAt: Value(nextCheckAt),
          consecutiveFailures: Value(consecutiveFailures),
          lastError: Value(lastError),
          unseenUpdate: Value(merged),
        ),
      );
    });
  }

  Future<void> clearUnseenUpdate(String ficId) {
    return (update(ficRefreshStates)..where((t) => t.ficId.equals(ficId))).write(
      const FicRefreshStateCompanion(unseenUpdate: Value(null)),
    );
  }

  Future<void> clearUnseenUpdates(Iterable<String> ficIds) {
    return (update(ficRefreshStates)..where((t) => t.ficId.isIn(ficIds))).write(
      const FicRefreshStateCompanion(unseenUpdate: Value(null)),
    );
  }

  Future<RefreshUpdate?> getUnseenUpdate(String ficId) async {
    final state = await (select(
      ficRefreshStates,
    )..where((t) => t.ficId.equals(ficId))).getSingleOrNull();
    return state?.unseenUpdate;
  }

  Future<void> resumeAuthRequired() {
    return (update(ficRefreshStates)..where((t) => t.lastError.equals(authRequiredError))).write(
      const FicRefreshStateCompanion(nextCheckAt: Value(null)),
    );
  }

  Stream<Map<String, RefreshUpdate>> watchUnseenUpdates() {
    return (select(ficRefreshStates)..where((t) => t.unseenUpdate.isNotNull()))
        .watch()
        .map((rows) => {for (final row in rows) row.ficId: row.unseenUpdate!})
        .distinct(mapEquals);
  }

  Stream<List<UnseenUpdateFic>> watchUnseenUpdateFics() {
    final query =
        select(ficRefreshStates).join([innerJoin(fics, fics.id.equalsExp(ficRefreshStates.ficId))])
          ..where(ficRefreshStates.unseenUpdate.isNotNull() & fics.isDeleted.equals(false))
          ..orderBy([OrderingTerm.desc(ficRefreshStates.lastCheckedAt)]);
    return query.watch().map(
      (rows) => [
        for (final row in rows)
          (fic: row.readTable(fics), update: row.readTable(ficRefreshStates).unseenUpdate!),
      ],
    );
  }

  Join<HasResultSet, dynamic> get _stateJoin =>
      leftOuterJoin(ficRefreshStates, ficRefreshStates.ficId.equalsExp(fics.id));

  Expression<bool> get _isCheckable =>
      fics.status.equalsValue(FicStatus.ongoing) &
      fics.isDeleted.equals(false) &
      fics.source.isNotNull() &
      fics.source.equals('').not();

  Expression<bool> _isDue(DateTime now) =>
      _isCheckable &
      (ficRefreshStates.nextCheckAt.isNull() |
          ficRefreshStates.nextCheckAt.isSmallerOrEqualValue(now));
}
