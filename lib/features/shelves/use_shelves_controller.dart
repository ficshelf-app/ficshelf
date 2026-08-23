import 'package:drift/drift.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/database/shelves_dao.dart';
import 'package:ficshelf/core/utils/app_notifications.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/routes/router.gr.dart';
import 'package:ficshelf/core/widgets/domain/shelf_edit_dialog.dart';
import 'package:flutter/material.dart';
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
    final result = await showDialog<ShelfEditDialogResult>(
      context: context,
      builder: (dialogContext) => ShelfEditDialog(shelf: shelf),
    );

    if (result == null) return;

    switch (result.action) {
      case .save:
        if (shelf == null) {
          await shelvesDao.createShelf(
            ShelfCompanion(
              name: Value(result.name!),
              description: Value(result.description),
              color: Value(result.color),
              icon: Value(result.icon),
            ),
          );
          if (context.mounted) {
            AppNotifications.showSuccess(context, 'Shelf created');
          }
        } else {
          await shelvesDao.updateShelf(
            ShelfCompanion(
              id: Value(shelf.id),
              name: Value(result.name!),
              description: Value(result.description),
              color: Value(result.color),
              icon: Value(result.icon),
            ),
          );
          if (context.mounted) {
            AppNotifications.showSuccess(context, 'Shelf updated');
          }
        }
      case .delete:
        if (shelf == null) return;
        await shelvesDao.deleteShelf(shelf.id);
        if (context.mounted) {
          AppNotifications.showSuccess(context, 'Shelf deleted');
        }
    }
  }, [context, shelvesDao]);

  final onOpenShelf = useCallback((Shelf shelf) {
    context.router.navigate(LibraryRoute(shelf: shelf.id));
  }, [context]);

  return (
    browseSnapshot: browseSnapshot,
    onOpenShelfDialog: onOpenShelfDialog,
    onOpenShelf: onOpenShelf,
  );
}
