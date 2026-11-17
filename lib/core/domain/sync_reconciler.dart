import 'package:ficshelf/core/database/database.dart';

/// Pure reconciliation logic for one sync round.
///
/// No Supabase, no Drift, no I/O: given local and remote snapshots plus a
/// `modifiedAt` accessor, it decides which rows to push to the remote and
/// which to apply locally (last write wins), and it normalizes fic_shelves
/// assignments against the winning fic/shelf states. Milestone unlocks are
/// merged by union instead, so an unlock is never lost.
abstract final class SyncReconciler {
  static SyncPlan<K, T> reconcile<K, T>({
    required Map<K, T> localByKey,
    required Map<K, T> remoteByKey,
    required DateTime Function(T value) modifiedAt,
  }) {
    final pushLocal = <T>[];
    final applyRemote = <T>[];
    final winners = <K, T>{};
    final keys = <K>{...localByKey.keys, ...remoteByKey.keys};

    for (final key in keys) {
      final local = localByKey[key];
      final remote = remoteByKey[key];

      if (local == null && remote != null) {
        winners[key] = remote;
        applyRemote.add(remote);
        continue;
      }

      if (remote == null && local != null) {
        winners[key] = local;
        pushLocal.add(local);
        continue;
      }

      if (local == null || remote == null) {
        continue;
      }

      if (modifiedAt(local).isAfter(modifiedAt(remote))) {
        winners[key] = local;
        if (local != remote) {
          pushLocal.add(local);
        }
      } else {
        winners[key] = remote;
        if (local != remote) {
          applyRemote.add(remote);
        }
      }
    }

    return SyncPlan(pushLocal: pushLocal, applyRemote: applyRemote, winners: winners);
  }

  static SyncPlan<String, MilestoneUnlock> mergeUnlocks(
    Iterable<MilestoneUnlock> local,
    Iterable<MilestoneUnlock> remote,
  ) {
    final localById = mapBy(local, (unlock) => unlock.milestoneId);
    final remoteById = mapBy(remote, (unlock) => unlock.milestoneId);
    final pushLocal = <MilestoneUnlock>[];
    final applyRemote = <MilestoneUnlock>[];
    final merged = <String, MilestoneUnlock>{};

    for (final id in {...localById.keys, ...remoteById.keys}) {
      final localUnlock = localById[id];
      final remoteUnlock = remoteById[id];
      final winner = switch ((localUnlock, remoteUnlock)) {
        (final local?, final remote?) => _unionUnlock(local, remote),
        _ => (localUnlock ?? remoteUnlock)!,
      };

      merged[id] = winner;
      if (winner != remoteUnlock) pushLocal.add(winner);
      if (winner != localUnlock) applyRemote.add(winner);
    }

    return SyncPlan(pushLocal: pushLocal, applyRemote: applyRemote, winners: merged);
  }

  static MilestoneUnlock _unionUnlock(MilestoneUnlock left, MilestoneUnlock right) {
    return MilestoneUnlock(
      milestoneId: left.milestoneId,
      unlockedAt: _earlier(left.unlockedAt, right.unlockedAt),
      seenAt: switch ((left.seenAt, right.seenAt)) {
        (final leftSeenAt?, final rightSeenAt?) => _earlier(leftSeenAt, rightSeenAt),
        (final leftSeenAt, final rightSeenAt) => leftSeenAt ?? rightSeenAt,
      },
      modifiedAt: right.modifiedAt.isAfter(left.modifiedAt) ? right.modifiedAt : left.modifiedAt,
    );
  }

  static DateTime _earlier(DateTime left, DateTime right) => right.isBefore(left) ? right : left;

  static Map<FicShelfKey, FicShelf> normalizeAssignments(
    Map<FicShelfKey, FicShelf> assignments,
    Map<String, Fic> finalFics,
    Map<String, Shelf> finalShelves,
  ) {
    return {
      for (final entry in assignments.entries)
        entry.key: _normalizeAssignment(entry.value, finalFics, finalShelves),
    };
  }

  static FicShelf _normalizeAssignment(
    FicShelf assignment,
    Map<String, Fic> finalFics,
    Map<String, Shelf> finalShelves,
  ) {
    if (assignment.isDeleted) {
      return assignment;
    }

    final fic = finalFics[assignment.ficId];
    final shelf = finalShelves[assignment.shelfId];
    final parentsActive = fic != null && !fic.isDeleted && shelf != null && !shelf.isDeleted;

    if (parentsActive) {
      return assignment;
    }

    final parentModifiedAt = [fic?.modifiedAt, shelf?.modifiedAt]
        .whereType<DateTime>()
        .fold<DateTime?>(null, (latest, value) {
          if (latest == null || value.isAfter(latest)) {
            return value;
          }
          return latest;
        });
    final tombstoneAt = parentModifiedAt != null && parentModifiedAt.isAfter(assignment.modifiedAt)
        ? parentModifiedAt
        : assignment.modifiedAt;

    return assignment.copyWith(isDeleted: true, modifiedAt: tombstoneAt);
  }

  static Map<K, T> mapBy<K, T>(Iterable<T> values, K Function(T value) keyOf) {
    return {for (final value in values) keyOf(value): value};
  }
}

class SyncPlan<K, T> {
  const new({required this.pushLocal, required this.applyRemote, required this.winners});
  final List<T> pushLocal;
  final List<T> applyRemote;
  final Map<K, T> winners;

  int get changeCount => pushLocal.length + applyRemote.length;
}

typedef FicShelfKey = ({String ficId, String shelfId});
