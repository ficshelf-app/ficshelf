import 'package:flutter_it/flutter_it.dart';
import 'package:injectable/injectable.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'injector.config.dart';

final getIt = GetIt.instance;

typedef Auth = GoTrueClient;

@InjectableInit()
Future<void> configureDependencies() =>
    (getIt
          ..registerFactory<SupabaseClient>(() => Supabase.instance.client)
          ..registerFactory<Auth>(() => Supabase.instance.client.auth))
        .init()
        .allReady();
