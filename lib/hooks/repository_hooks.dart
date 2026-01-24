import 'package:ficshelf/database/database.dart';
import 'package:ficshelf/database/fics_dao.dart';
import 'package:ficshelf/services/sync_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Database _db = Database();

FicsDao useDb() {
  return _db.ficsDao;
}

GoTrueClient useAuth() {
  return Supabase.instance.client.auth;
}

User? useCurrentUser() {
  return Supabase.instance.client.auth.currentUser;
}

SyncService _syncService = SyncService(
  ficsDao: _db.ficsDao,
  supabase: Supabase.instance.client,
);

SyncService useSyncService() {
  return _syncService;
}