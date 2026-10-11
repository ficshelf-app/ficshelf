import 'package:ficfetch/ficfetch.dart';
import 'package:get_it/get_it.dart';
import 'package:http/http.dart' as http;
import 'package:injectable/injectable.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:ficshelf/router.dart';
import 'package:ficshelf/core/network/ficfetch_http_client_web.dart'
    if (dart.library.ffi) 'package:ficshelf/core/network/ficfetch_http_client_io.dart';

import 'injector.config.dart';

final getIt = GetIt.instance;

typedef Auth = GoTrueClient;

@InjectableInit(ignoreUnregisteredTypes: [SupabaseClient, Auth, http.Client, FicfetchClient])
Future<void> configureDependencies() =>
    (getIt
          ..registerFactory<SupabaseClient>(() => Supabase.instance.client)
          ..registerFactory<Auth>(() => Supabase.instance.client.auth)
          ..registerFactory<http.Client>(createFicfetchHttpClient)
          ..registerSingleton<FicfetchClient>(
            FicfetchClient(
              getIt<http.Client>(),
              proxyClient: createFicfetchProxyClient(),
              useFicHub: true,
            ),
          )
          ..registerSingleton<AppRouter>(AppRouter()))
        .init()
        .allReady();
