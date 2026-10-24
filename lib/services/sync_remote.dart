import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/network/dto/supabase_fic.dart';
import 'package:ficshelf/core/network/dto/supabase_fic_shelf.dart';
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

  Future<List<Fic>> fetchFics(String userId) async {
    final response = await _supabase.from('fics').select().eq('user_id', userId);
    return response.map((json) => SupabaseFic.fromJson(json).toFic()).toList(growable: false);
  }

  Future<List<Shelf>> fetchShelves(String userId) async {
    final response = await _supabase.from('shelves').select().eq('user_id', userId);
    return response.map((json) => SupabaseShelf.fromJson(json).toShelf()).toList(growable: false);
  }

  Future<List<FicShelf>> fetchAssignments(String userId) async {
    final response = await _supabase.from('fic_shelves').select().eq('user_id', userId);
    return response
        .map((json) => SupabaseFicShelf.fromJson(json).toFicShelf())
        .toList(growable: false);
  }

  Future<void> pushFics(List<Fic> fics, String userId) async {
    if (fics.isEmpty) {
      return;
    }

    await _supabase
        .from('fics')
        .upsert(fics.map((fic) => SupabaseFic.fromFic(fic, userId).toJson()).toList());
  }

  Future<void> pushShelves(List<Shelf> shelves, String userId) async {
    if (shelves.isEmpty) {
      return;
    }

    await _supabase
        .from('shelves')
        .upsert(shelves.map((shelf) => SupabaseShelf.fromShelf(shelf, userId).toJson()).toList());
  }

  Future<void> pushAssignments(List<FicShelf> assignments, String userId) async {
    if (assignments.isEmpty) {
      return;
    }

    await _supabase
        .from('fic_shelves')
        .upsert(
          assignments
              .map((assignment) => SupabaseFicShelf.fromFicShelf(assignment, userId).toJson())
              .toList(),
        );
  }
}
