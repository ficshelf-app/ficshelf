import 'package:mockito/mockito.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:internet_connection_checker_plus/internet_connection_checker_plus.dart';

// Mock for LocalAuthentication used in biometric authentication
class MockLocalAuthentication extends Mock implements LocalAuthentication {}

// Mock for SharedPreferences
class MockSharedPreferences extends Mock implements SharedPreferences {}

// Mock for Supabase Client
class MockSupabaseClient extends Mock implements SupabaseClient {}

// Mock for Supabase Auth
class MockGoTrueClient extends Mock implements GoTrueClient {}

// Mock for Supabase User
class MockUser extends Mock implements User {
  MockUser({
    required this.id,
    this.email = 'test@example.com',
    this.userMetadata,
  });

  @override
  final String id;
  @override
  final String email;
  @override
  final Map<String, dynamic>? userMetadata;

  @override
  String get createdAt => DateTime.now().toIso8601String();
}

// Mock for InternetConnection
class MockInternetConnection extends Mock implements InternetConnection {}

/// Helper function to create a test Supabase user
MockUser createTestSupabaseUser({
  required String id,
  String? email,
  Map<String, dynamic>? userMetadata,
}) {
  return MockUser(
    id: id,
    email: email ?? 'test@example.com',
    userMetadata: userMetadata,
  );
}
