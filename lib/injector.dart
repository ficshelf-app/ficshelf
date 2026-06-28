import 'package:curl_impersonate_dart/curl_impersonate_dart.dart';
import 'package:dio/dio.dart';
import 'package:dio_smart_retry/dio_smart_retry.dart';
import 'package:ficfetch/ficfetch.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:get_it/get_it.dart';
import 'package:http/http.dart' as http;
import 'package:injectable/injectable.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:ficshelf/router.dart';
import 'package:ficshelf/services/ficfetch_proxy_client.dart';

import 'injector.config.dart';

final getIt = GetIt.instance;

typedef Auth = GoTrueClient;

@InjectableInit(ignoreUnregisteredTypes: [SupabaseClient, Auth])
Future<void> configureDependencies() =>
    (getIt
          ..registerFactory<SupabaseClient>(() => Supabase.instance.client)
          ..registerFactory<Auth>(() => Supabase.instance.client.auth)
          ..registerFactory<Dio>(() {
            final dio = Dio();
            dio.options.headers["User-Agent"] = "FicShelf/1.0.0 +admin@ficshelf.app";
            dio.interceptors.add(
              RetryInterceptor(
                dio: dio,
                retries: 3,
                retryDelays: [
                  const Duration(seconds: 1),
                  const Duration(seconds: 2),
                  const Duration(seconds: 3),
                ],
              ),
            );
            return dio;
          })
          ..registerFactory<http.Client>(() {
            // ponytail: desktop fallback — CurlImpersonateClient uses stdlib http on macOS/Windows/Linux
            if (kIsWeb) {
              return FicfetchProxyClient(
                dotenv.env['FICFETCH_PROXY_URL'] ?? 'https://api.ficshelf.app',
              );
            }
            return CurlImpersonateClient(defaultImpersonate: BrowserProfile.chromeAndroid);
          })
          ..registerSingleton<FicfetchClient>(FicfetchClient(getIt<http.Client>()))
          ..registerSingleton<AppRouter>(AppRouter()))
        .init()
        .allReady();
