import 'package:drift/drift.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/database/shelves_dao.dart';
import 'package:ficshelf/services/user_service.dart';

Future<void> createDefaultFavoritesShelf(ShelvesDao shelvesDao) {
  return shelvesDao.createShelf(
    const ShelfCompanion(name: Value('Favorites'), color: Value('red'), icon: Value('favorite')),
  );
}

Future<void> loginAsOfflineUser({
  required UserService userService,
  required ShelvesDao shelvesDao,
}) async {
  await userService.loginAsOfflineUser();
  await createDefaultFavoritesShelf(shelvesDao);
}
