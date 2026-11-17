import 'package:ficshelf/core/database/fics_dao.dart';
import 'package:ficshelf/core/environments.dart';
import 'package:ficshelf/core/utils/error_reporter.dart';
import 'package:injectable/injectable.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Clears the whole library.
///
/// Remote milestone unlocks are deleted first, on a short leash, so auto-sync
/// cannot pull them back; fic deletions reach the remote through purge
/// tombstones during sync.
@Environment(appEnvironment)
@singleton
class TrashService {
  new(this._ficsDao, this._supabase, this._errorReporter);
  final FicsDao _ficsDao;
  final SupabaseClient _supabase;
  final ErrorReporter _errorReporter;

  static const _remoteTimeout = Duration(seconds: 3);

  Future<void> deleteAllFics() async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId != null) {
      try {
        await _supabase
            .from('milestone_unlocks')
            .delete()
            .eq('user_id', userId)
            .timeout(_remoteTimeout);
      } catch (e, stackTrace) {
        _errorReporter.log(e, stackTrace);
      }
    }
    await _ficsDao.deleteAllFics();
  }
}
