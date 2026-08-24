import 'package:ficshelf/core/database/fics_dao.dart';
import 'package:injectable/injectable.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Permanent deletion with remote mirroring to Supabase.
///
/// The trash feature uses these operations when the active user is online so
/// that remote rows do not resurrect via sync; offline callers use the DAO
/// directly and this service stays dormant.
@singleton
class TrashService {
  final FicsDao _ficsDao;
  final SupabaseClient _supabase;

  TrashService(this._ficsDao, this._supabase);

  Future<void> deleteAllFics() async {
    await _supabase.from('fics').delete().eq('user_id', _supabase.auth.currentUser!.id);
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
