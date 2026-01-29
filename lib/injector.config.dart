// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format width=80

// **************************************************************************
// InjectableConfigGenerator
// **************************************************************************

// ignore_for_file: type=lint
// coverage:ignore-file

// ignore_for_file: no_leading_underscores_for_library_prefixes
import 'package:ficshelf/database/database.dart' as _i334;
import 'package:ficshelf/database/fics_dao.dart' as _i1016;
import 'package:ficshelf/services/auto_sync_service.dart' as _i513;
import 'package:ficshelf/services/connection_service.dart' as _i575;
import 'package:ficshelf/services/sync_service.dart' as _i386;
import 'package:ficshelf/services/user_service.dart' as _i277;
import 'package:ficshelf/utils/error_reporter.dart' as _i722;
import 'package:ficshelf/utils/settings.dart' as _i355;
import 'package:get_it/get_it.dart' as _i174;
import 'package:injectable/injectable.dart' as _i526;
import 'package:supabase_flutter/supabase_flutter.dart' as _i454;

extension GetItInjectableX on _i174.GetIt {
  // initializes the registration of main-scope dependencies inside of GetIt
  _i174.GetIt init({
    String? environment,
    _i526.EnvironmentFilter? environmentFilter,
  }) {
    final gh = _i526.GetItHelper(this, environment, environmentFilter);
    gh.singleton<_i334.Database>(() => _i334.Database.create());
    gh.singleton<_i722.ErrorReporter>(() => _i722.ErrorReporter());
    gh.singletonAsync<_i355.Settings>(() => _i355.Settings.create());
    gh.singleton<_i1016.FicsDao>(() => _i1016.FicsDao(gh<_i334.Database>()));
    gh.singleton<_i386.SyncService>(
      () => _i386.SyncService(
        ficsDao: gh<_i1016.FicsDao>(),
        supabase: gh<_i454.SupabaseClient>(),
      ),
    );
    gh.singletonAsync<_i277.UserService>(
      () => _i277.UserService.create(
        gh<_i1016.FicsDao>(),
        gh<_i386.SyncService>(),
      ),
    );
    gh.singletonAsync<_i513.AutoSyncService>(
      () async => _i513.AutoSyncService(
        gh<_i1016.FicsDao>(),
        gh<_i386.SyncService>(),
        await getAsync<_i277.UserService>(),
      ),
    );
    gh.singletonAsync<_i575.ConnectionService>(
      () async => _i575.ConnectionService.create(
        await getAsync<_i513.AutoSyncService>(),
        await getAsync<_i277.UserService>(),
      ),
    );
    return this;
  }
}
