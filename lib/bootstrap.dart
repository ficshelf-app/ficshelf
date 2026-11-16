import 'package:ficshelf/core/environments.dart';
import 'package:ficshelf/injector.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Future<void> bootstrapCore({required String environment}) async {
  await dotenv.load(isOptional: true);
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
  final resolvedValue = value.isNotEmpty ? value : dotenv.env[name];
  if (resolvedValue == null || resolvedValue.trim().isEmpty) {
    throw StateError(
      'Missing required environment value: $name. '
      'Provide it in .env or with --dart-define=$name=...',
    );
  }
  return resolvedValue;
}
