import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:ficshelf/repositories/fic_repository.dart';

FicRepository useFicRepository() {
  return FicRepository();
}

User? useCurrentUser() {
  return FicRepository().currentUser;
}

GoTrueClient useAuth() {
  return FicRepository().auth;
}
