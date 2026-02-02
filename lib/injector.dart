import 'package:get_it/get_it.dart';
import 'package:injectable/injectable.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:ficshelf/router.dart';

import 'injector.config.dart';

final getIt = GetIt.instance;

typedef Auth = GoTrueClient;

@InjectableInit(ignoreUnregisteredTypes: [SupabaseClient, Auth])
Future<void> configureDependencies() =>
    (getIt
          ..registerFactory<SupabaseClient>(() => Supabase.instance.client)
          ..registerFactory<Auth>(() => Supabase.instance.client.auth)
          ..registerSingleton<AppRouter>(AppRouter()))
        .init()
        .allReady();
