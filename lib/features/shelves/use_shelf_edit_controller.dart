import 'package:drift/drift.dart' hide Column;
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/database/shelves_dao.dart';
import 'package:ficshelf/core/utils/app_notifications.dart';
import 'package:ficshelf/core/utils/error_reporter.dart';
import 'package:ficshelf/core/utils/run_confirmed_action.dart';
import 'package:ficshelf/injector.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

typedef ShelfEditControllerState = ({
  GlobalKey<FormState> formKey,
  TextEditingController nameController,
  TextEditingController descriptionController,
  ValueNotifier<String?> selectedIcon,
  ValueNotifier<String?> selectedColor,
  bool isExisting,
  bool isDirty,
  ValueNotifier<bool> isWorking,
  Future<void> Function() save,
  Future<void> Function() delete,
});

typedef _ShelfFields = (String name, String description, String? icon, String? color);

ShelfEditControllerState useShelfEditController({String? shelfId}) {
  final context = useContext();
  final shelvesDao = getIt<ShelvesDao>();

  final formKey = useMemoized(GlobalKey<FormState>.new);
  final nameController = useTextEditingController();
  final descriptionController = useTextEditingController();
  final selectedIcon = useState<String?>(null);
  final selectedColor = useState<String?>(null);
  final isWorking = useState(false);
  final initial = useRef<_ShelfFields>(('', '', null, null));
  useListenable(
    Listenable.merge([nameController, descriptionController, selectedIcon, selectedColor]),
  );
  final isDirty =
      (nameController.text, descriptionController.text, selectedIcon.value, selectedColor.value) !=
      initial.value;

  useEffect(() {
    if (shelfId == null) return null;
    var cancelled = false;
    () async {
      final shelf = await shelvesDao.getShelfById(shelfId).getSingleOrNull();
      if (cancelled || shelf == null) return;
      initial.value = (shelf.name, shelf.description ?? '', shelf.icon, shelf.color);
      nameController.text = shelf.name;
      descriptionController.text = shelf.description ?? '';
      selectedIcon.value = shelf.icon;
      selectedColor.value = shelf.color;
    }();
    return () {
      cancelled = true;
    };
  }, [shelfId]);

  Future<void> save() async {
    if (isWorking.value) return;
    if (formKey.currentState?.validate() != true) return;

    final description = descriptionController.text.trim();
    final shelf = ShelfCompanion(
      id: Value.absentIfNull(shelfId),
      name: Value(nameController.text.trim()),
      description: Value(description.isEmpty ? null : description),
      color: Value(selectedColor.value),
      icon: Value(selectedIcon.value),
    );

    isWorking.value = true;
    try {
      if (shelfId == null) {
        final created = await shelvesDao.createShelf(shelf);
        if (context.mounted) {
          AppNotifications.showSuccess(context, 'Shelf created');
          Navigator.of(context).pop<Shelf>(created);
        }
      } else {
        await shelvesDao.updateShelf(shelf);
        if (context.mounted) {
          AppNotifications.showSuccess(context, 'Shelf updated');
          Navigator.of(context).pop<Shelf>();
        }
      }
    } catch (e, st) {
      getIt<ErrorReporter>().handle(
        e,
        st,
        context: context.mounted ? context : null,
        message: "Couldn't save shelf. Try again",
      );
    } finally {
      if (context.mounted) isWorking.value = false;
    }
  }

  Future<void> delete() async {
    if (shelfId == null || isWorking.value) return;

    await runConfirmedAction(
      context,
      icon: M3EIcons.delete_outline,
      title: 'Delete shelf?',
      body:
          'Are you sure you want to delete "${nameController.text}"? Fics on this shelf will not be deleted.',
      confirmLabel: 'Delete',
      isDestructive: true,
      errorMessage: "Couldn't delete shelf. Try again",
      action: () async {
        isWorking.value = true;
        try {
          await shelvesDao.deleteShelf(shelfId);
          if (context.mounted) {
            AppNotifications.showSuccess(context, 'Shelf deleted');
            Navigator.of(context).pop<Shelf>();
          }
        } finally {
          if (context.mounted) isWorking.value = false;
        }
      },
    );
  }

  return (
    formKey: formKey,
    nameController: nameController,
    descriptionController: descriptionController,
    selectedIcon: selectedIcon,
    selectedColor: selectedColor,
    isExisting: shelfId != null,
    isDirty: isDirty,
    isWorking: isWorking,
    save: save,
    delete: delete,
  );
}
