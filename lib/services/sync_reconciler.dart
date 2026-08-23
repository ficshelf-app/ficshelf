import 'package:ficshelf/core/database/database.dart';

/// Pure last-write-wins reconciliation logic for one sync round.
///
/// No Supabase, no Drift, no I/O: given local and remote snapshots plus a
/// `modifiedAt` accessor, it decides which rows to push to the remote and
/// which to apply locally, and it normalizes fic_shelves assignments against
/// the winning fic/shelf states.
class SyncReconciler {
  const SyncReconciler();

  SyncPlan<K, T> reconcile<K, T>({
    required Map<K, T> localByKey,
    required Map<K, T> remoteByKey,
    required DateTime Function(T value) modifiedAt,
    required bool Function(T left, T right) areEqual,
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
        if (!areEqual(local, remote)) {
          pushLocal.add(local);
        }
      } else {
        winners[key] = remote;
        if (!areEqual(local, remote)) {
          applyRemote.add(remote);
        }
      }
    }

    return SyncPlan(pushLocal: pushLocal, applyRemote: applyRemote, winners: winners);
  }

  Map<FicShelfKey, FicShelf> normalizeAssignments(
    Map<FicShelfKey, FicShelf> assignments,
    Map<String, Fic> finalFics,
    Map<String, Shelf> finalShelves,
  ) {
    return {
      for (final entry in assignments.entries)
        entry.key: _normalizeAssignment(entry.value, finalFics, finalShelves),
    };
  }

  FicShelf _normalizeAssignment(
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

  bool ficsEqual(Fic left, Fic right) {
    return left.id == right.id &&
        left.title == right.title &&
        left.author == right.author &&
        left.words == right.words &&
        left.source == right.source &&
        left.description == right.description &&
        left.chapters == right.chapters &&
        left.status == right.status &&
        left.readStatus == right.readStatus &&
        left.readChapter == right.readChapter &&
        left.rating == right.rating &&
        left.review == right.review &&
        left.tags == right.tags &&
        sameDateTime(left.createdAt, right.createdAt) &&
        sameDateTime(left.updatedAt, right.updatedAt) &&
        sameDateTime(left.addedAt, right.addedAt) &&
        sameDateTime(left.finishedAt, right.finishedAt) &&
        sameDateTime(left.modifiedAt, right.modifiedAt) &&
        left.isDeleted == right.isDeleted;
  }

  bool shelvesEqual(Shelf left, Shelf right) {
    return left.id == right.id &&
        left.name == right.name &&
        left.color == right.color &&
        left.description == right.description &&
        left.icon == right.icon &&
        sameDateTime(left.createdAt, right.createdAt) &&
        sameDateTime(left.updatedAt, right.updatedAt) &&
        sameDateTime(left.modifiedAt, right.modifiedAt) &&
        left.isDeleted == right.isDeleted;
  }

  bool assignmentsEqual(FicShelf left, FicShelf right) {
    return left.ficId == right.ficId &&
        left.shelfId == right.shelfId &&
        sameDateTime(left.modifiedAt, right.modifiedAt) &&
        left.isDeleted == right.isDeleted;
  }

  bool sameDateTime(DateTime? left, DateTime? right) {
    if (left == null || right == null) {
      return left == right;
    }

    return left.isAtSameMomentAs(right);
  }
}

class SyncPlan<K, T> {
  final List<T> pushLocal;
  final List<T> applyRemote;
  final Map<K, T> winners;

  const SyncPlan({required this.pushLocal, required this.applyRemote, required this.winners});

  int get changeCount => pushLocal.length + applyRemote.length;
}

typedef FicShelfKey = ({String ficId, String shelfId});
