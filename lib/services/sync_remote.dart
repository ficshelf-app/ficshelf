import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/network/dto/supabase_fic.dart';
import 'package:ficshelf/core/network/dto/supabase_fic_shelf.dart';
import 'package:ficshelf/core/network/dto/supabase_milestone_unlock.dart';
import 'package:ficshelf/core/network/dto/supabase_shelf.dart';
import 'package:ficshelf/services/sync_service.dart' show SyncService;
import 'package:supabase_flutter/supabase_flutter.dart';

/// Supabase transport for the sync pipeline.
///
/// Owns every remote read and write for one user: table names, the DTO mapping
/// in both directions, and the no-op short-circuit on empty pushes. It holds no
/// merge policy and no local state — deciding *what* to push is
/// `SyncReconciler`'s job, and applying it is `SyncService`'s.
///
/// Constructed by [SyncService] from the `SupabaseClient` it already holds, so
/// it is deliberately not an `@injectable` singleton: nothing resolves it
/// independently, and a DI registration for it would be a second instance
/// nobody uses. Reach for injection only if a second consumer appears.
class SyncRemote {
  new(this._supabase);
  final SupabaseClient _supabase;

  Future<List<T>> _fetch<T>(
    String table,
    String userId,
    T Function(Map<String, dynamic> json) fromJson,
  ) async {
    final response = await _supabase.from(table).select().eq('user_id', userId);
    return response.map(fromJson).toList(growable: false);
  }

  Future<void> _push<T>(
    String table,
    List<T> rows,
    Map<String, dynamic> Function(T row) toJson,
  ) async {
    if (rows.isEmpty) {
      return;
    }

    await _supabase.from(table).upsert(rows.map(toJson).toList());
  }

  Future<List<Fic>> fetchFics(String userId) =>
      _fetch('fics', userId, (json) => SupabaseFic.fromJson(json).toFic());

  Future<List<Shelf>> fetchShelves(String userId) =>
      _fetch('shelves', userId, (json) => SupabaseShelf.fromJson(json).toShelf());

  Future<List<FicShelf>> fetchAssignments(String userId) =>
      _fetch('fic_shelves', userId, (json) => SupabaseFicShelf.fromJson(json).toFicShelf());

  Future<List<MilestoneUnlock>> fetchMilestoneUnlocks(String userId) => _fetch(
    'milestone_unlocks',
    userId,
    (json) => SupabaseMilestoneUnlock.fromJson(json).toUnlock(),
  );

  Future<void> pushFics(List<Fic> fics, String userId) =>
      _push('fics', fics, (fic) => SupabaseFic.fromFic(fic, userId).toJson());

  Future<void> pushShelves(List<Shelf> shelves, String userId) =>
      _push('shelves', shelves, (shelf) => SupabaseShelf.fromShelf(shelf, userId).toJson());

  Future<void> pushAssignments(List<FicShelf> assignments, String userId) => _push(
    'fic_shelves',
    assignments,
    (assignment) => SupabaseFicShelf.fromFicShelf(assignment, userId).toJson(),
  );

  Future<void> pushMilestoneUnlocks(List<MilestoneUnlock> unlocks, String userId) => _push(
    'milestone_unlocks',
    unlocks,
    (unlock) => SupabaseMilestoneUnlock.fromUnlock(unlock, userId).toJson(),
  );
}
