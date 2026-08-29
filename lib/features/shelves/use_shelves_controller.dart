import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/database/shelves_dao.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/router.gr.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:auto_route/auto_route.dart';

typedef ShelvesControllerState = ({
  AsyncSnapshot<List<ShelfBrowseData>> browseSnapshot,
  Future<void> Function([Shelf? shelf]) onOpenShelfDialog,
  void Function(Shelf shelf) onOpenShelf,
});

ShelvesControllerState useShelvesController() {
  final context = useContext();
  final shelvesDao = getIt<ShelvesDao>();

  final browseSnapshot = useStream(useMemoized(() => shelvesDao.queryShelfBrowseData()));

  final onOpenShelfDialog = useCallback(([Shelf? shelf]) async {
    await context.router.push<Shelf>(ShelfEditRoute(shelfId: shelf?.id));
  }, [context]);

  final onOpenShelf = useCallback((Shelf shelf) {
    context.router.navigate(LibraryRoute(shelf: shelf.id));
  }, [context]);

  return (
    browseSnapshot: browseSnapshot,
    onOpenShelfDialog: onOpenShelfDialog,
    onOpenShelf: onOpenShelf,
  );
}
