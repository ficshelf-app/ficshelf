import 'package:ficshelf/core/environments.dart';
import 'package:ficshelf/injector.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Future<void> bootstrapCore({required String environment}) async {
  if (environment == appEnvironment) {
    await Supabase.initialize(
      url: _requiredEnv('SUPABASE_URL'),
      publishableKey: _requiredEnv('SUPABASE_ANON_KEY'),
    );
  }
  await configureDependencies(environment: environment);
}

String _requiredEnv(String name) {
  final value = switch (name) {
    'SUPABASE_URL' => const String.fromEnvironment('SUPABASE_URL'),
    'SUPABASE_ANON_KEY' => const String.fromEnvironment('SUPABASE_ANON_KEY'),
    _ => '',
  };
  if (value.trim().isEmpty) {
    throw StateError(
      'Missing required environment value: $name. '
      'Run with --dart-define-from-file=.env or --dart-define=$name=...',
    );
  }
  return value;
}
