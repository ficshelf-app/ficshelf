import 'package:ficshelf/models/app_user.dart';
import 'package:ficshelf/services/user_service.dart';

AppUser? useCurrentUser() => UserService().currentUser.value;
bool get isLoggedIn => UserService().isLoggedIn;
