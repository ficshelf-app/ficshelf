import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';

typedef Query = PostgrestFilterBuilder<List<Map<String, dynamic>>>;

SupabaseClient useClient() => Supabase.instance.client;

GoTrueClient useAuth() => useClient().auth;

User? useCurrentUser() => useAuth().currentUser;

final formatter = DateFormat('yyyy-MM-dd HH-mm');

extension DateTimeFormatting on DateTime {
  String toDbDate() {
    return formatter.format(this);
  }
}
