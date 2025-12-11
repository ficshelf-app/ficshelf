import 'package:supabase_flutter/supabase_flutter.dart';

typedef Query = PostgrestFilterBuilder<List<Map<String, dynamic>>>;

SupabaseClient useClient() => Supabase.instance.client;

GoTrueClient useAuth() => useClient().auth;

User? useCurrentUser() => useAuth().currentUser;
