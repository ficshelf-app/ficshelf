import 'package:auto_route/auto_route.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/database/shelves_dao.dart';
import 'package:ficshelf/features/shelves/shelf_edit_sheet.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/router.gr.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_ui/material_ui.dart';

typedef ShelvesControllerState = ({
  AsyncSnapshot<List<ShelfBrowseData>> browseSnapshot,
  Future<void> Function([Shelf? shelf]) onOpenShelfDialog,
  void Function(Shelf shelf) onOpenShelf,
  VoidCallback onRetry,
});

ShelvesControllerState useShelvesController() {
  final context = useContext();
  final shelvesDao = getIt<ShelvesDao>();

  final attempt = useState(0);
  final browseSnapshot = useStream(useMemoized(shelvesDao.queryShelfBrowseData, [attempt.value]));
  final onRetry = useCallback(() => attempt.value++, [attempt]);

  final onOpenShelfDialog = useCallback(([Shelf? shelf]) async {
    await ShelfEditSheet.show(context, shelfId: shelf?.id);
  }, [context]);

  final onOpenShelf = useCallback((Shelf shelf) {
    context.router.navigate(LibraryRoute(shelf: shelf.id));
  }, [context]);

  return (
    browseSnapshot: browseSnapshot,
    onOpenShelfDialog: onOpenShelfDialog,
    onOpenShelf: onOpenShelf,
    onRetry: onRetry,
  );
}
