import 'package:ficfetch/ficfetch.dart';
import 'package:ficshelf/core/environments.dart';
import 'package:ficshelf/core/network/ficfetch_http_client_web.dart'
    if (dart.library.ffi) 'package:ficshelf/core/network/ficfetch_http_client_io.dart';
import 'package:ficshelf/core/utils/settings.dart';
import 'package:ficshelf/injector.config.dart';
import 'package:ficshelf/router.dart';
import 'package:flutter/foundation.dart';
import 'package:get_it/get_it.dart';
import 'package:http/http.dart' as http;
import 'package:injectable/injectable.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final GetIt getIt = GetIt.instance;

typedef Auth = GoTrueClient;

@InjectableInit(ignoreUnregisteredTypes: [SupabaseClient, Auth, http.Client, FicfetchClient])
Future<void> configureDependencies({required String environment}) {
  getIt
    ..registerFactory<http.Client>(createFicfetchHttpClient)
    ..registerSingleton<FicfetchClient>(
      FicfetchClient(
        getIt<http.Client>(),
        proxyClient: createFicfetchProxyClient(),
        ffnScrapeLimit: kIsWeb ? null : ffnScrapeChapterLimit,
      ),
    );
  if (environment == appEnvironment) {
    getIt
      ..registerFactory<SupabaseClient>(() => Supabase.instance.client)
      ..registerFactory<Auth>(() => Supabase.instance.client.auth)
      ..registerSingleton<AppRouter>(AppRouter());
  }
  return getIt.init(environment: environment).allReady();
}

@module
abstract class SettingsModule {
  @Environment(appEnvironment)
  @singleton
  Future<Settings> appSettings() => Settings.create();

  @Environment(backgroundEnvironment)
  @singleton
  Future<Settings> backgroundSettings() => Settings.create(checkBiometrics: false);
}
