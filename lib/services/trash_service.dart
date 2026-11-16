import 'package:ficshelf/core/database/fics_dao.dart';
import 'package:ficshelf/core/environments.dart';
import 'package:injectable/injectable.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Permanent deletion with remote mirroring to Supabase.
///
/// The trash feature uses these operations when the active user is online so
/// that remote rows do not resurrect via sync; offline callers use the DAO
/// directly and this service stays dormant.
@Environment(appEnvironment)
@singleton
class TrashService {
  new(this._ficsDao, this._supabase);
  final FicsDao _ficsDao;
  final SupabaseClient _supabase;

  Future<void> deleteAllFics() async {
    final userId = _supabase.auth.currentUser!.id;
    await _supabase.from('fics').delete().eq('user_id', userId);
    await _supabase.from('milestone_unlocks').delete().eq('user_id', userId);
    await _ficsDao.deleteAllFics();
  }

  Future<void> permanentlyDeleteFic(String ficId) async {
    await _supabase
        .from('fics')
        .delete()
        .eq('id', ficId)
        .eq('user_id', _supabase.auth.currentUser!.id);
    await _ficsDao.permanentlyDeleteFic(ficId);
  }

  Future<void> permanentlyDeleteAllDeleted() async {
    await _supabase.from('fics').delete().eq('is_deleted', true);
    await _ficsDao.permanentlyDeleteAllDeleted();
  }
}
