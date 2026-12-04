import 'package:drift/drift.dart' show DataClass, ValueSerializer;
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/services/sync_service.dart' show SyncService;
import 'package:supabase_flutter/supabase_flutter.dart';

const remoteJson = _UtcJsonSerializer();

class _UtcJsonSerializer extends ValueSerializer {
  const new();
  static const _defaults = ValueSerializer.defaults();

  @override
  dynamic toJson<T>(T value) =>
      value is DateTime ? value.toUtc().toIso8601String() : _defaults.toJson(value);

  @override
  T fromJson<T>(dynamic json) => switch (_defaults.fromJson<T>(json)) {
    final DateTime value => value.toLocal() as T,
    final value => value,
  };
}

/// Supabase transport for the sync pipeline.
///
/// Owns every remote read and write for one user: table names, the row JSON
/// mapping in both directions, and the no-op short-circuit on empty pushes. It
/// holds no merge policy and no local state — deciding *what* to push is
/// `SyncReconciler`'s job, and applying it is `SyncService`'s.
///
/// Constructed by [SyncService] from the `SupabaseClient` it already holds, so
/// it is deliberately not an `@injectable` singleton: nothing resolves it
/// independently, and a DI registration for it would be a second instance
/// nobody uses. Reach for injection only if a second consumer appears.
class SyncRemote {
  new(this._supabase);
  final SupabaseClient _supabase;

  static const _pageSize = 1000;
  static const _pushChunkSize = 500;
  static const _deleteChunkSize = 100;
  static const _requestTimeout = Duration(seconds: 30);

  Future<List<T>> _fetch<T>(
    String table,
    String userId,
    List<String> orderBy,
    T Function(Map<String, dynamic> json) fromJson,
  ) async {
    final rows = <T>[];
    while (true) {
      PostgrestTransformBuilder<PostgrestList> query = _supabase
          .from(table)
          .select()
          .eq('user_id', userId);
      for (final column in orderBy) {
        query = query.order(column);
      }
      final page = await _send(query.range(rows.length, rows.length + _pageSize - 1));
      rows.addAll(page.map(fromJson));
      if (page.length < _pageSize) {
        return rows;
      }
    }
  }

  Future<void> _push(String table, List<DataClass> rows, String userId) async {
    for (var start = 0; start < rows.length; start += _pushChunkSize) {
      final chunk = rows
          .skip(start)
          .take(_pushChunkSize)
          .map((row) => {...row.toJson(serializer: remoteJson), 'user_id': userId})
          .toList();
      await _send(_supabase.from(table).upsert(chunk));
    }
  }

  Future<T> _send<T>(Future<T> request) => request.timeout(_requestTimeout);

  Future<List<Fic>> fetchFics(String userId) =>
      _fetch('fics', userId, ['id'], (json) => Fic.fromJson(json, serializer: remoteJson));

  Future<List<Shelf>> fetchShelves(String userId) => _fetch(
    'shelves',
    userId,
    ['id'],
    (json) => Shelf.fromJson({
      ...json,
      'created_at': json['created_at'] ?? json['modified_at'],
    }, serializer: remoteJson),
  );

  Future<List<FicShelf>> fetchAssignments(String userId) => _fetch('fic_shelves', userId, [
    'fic_id',
    'shelf_id',
  ], (json) => FicShelf.fromJson(json, serializer: remoteJson));

  Future<List<MilestoneUnlock>> fetchMilestoneUnlocks(String userId) => _fetch(
    'milestone_unlocks',
    userId,
    ['milestone_id'],
    (json) => MilestoneUnlock.fromJson(json, serializer: remoteJson),
  );

  Future<List<PurgedFic>> fetchPurges(String userId) => _fetch('purged_fics', userId, [
    'fic_id',
  ], (json) => PurgedFic.fromJson(json, serializer: remoteJson));

  Future<void> pushPurges(List<PurgedFic> purges, String userId) =>
      _push('purged_fics', purges, userId);

  Future<void> deleteFics(List<String> ficIds, String userId) async {
    for (var start = 0; start < ficIds.length; start += _deleteChunkSize) {
      final chunk = ficIds.skip(start).take(_deleteChunkSize).toList();
      await _send(_supabase.from('fics').delete().eq('user_id', userId).inFilter('id', chunk));
    }
  }

  Future<void> deleteMilestoneUnlocks(String userId) =>
      _send(_supabase.from('milestone_unlocks').delete().eq('user_id', userId));

  Future<void> pushFics(List<Fic> fics, String userId) => _push('fics', fics, userId);

  Future<void> pushShelves(List<Shelf> shelves, String userId) => _push('shelves', shelves, userId);

  Future<void> pushAssignments(List<FicShelf> assignments, String userId) =>
      _push('fic_shelves', assignments, userId);

  Future<void> pushMilestoneUnlocks(List<MilestoneUnlock> unlocks, String userId) =>
      _push('milestone_unlocks', unlocks, userId);
}
