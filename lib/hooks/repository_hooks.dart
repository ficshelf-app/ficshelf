import 'package:ficshelf/repositories/fic_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

FicRepository useFicRepository() {
  return FicRepository();
}

User? useCurrentUser() {
  return FicRepository().currentUser;
}

GoTrueClient useAuth() {
  return FicRepository().auth;
}
