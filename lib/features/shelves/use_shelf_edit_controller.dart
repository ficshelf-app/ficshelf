import 'package:drift/drift.dart' hide Column;
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/database/shelves_dao.dart';
import 'package:ficshelf/core/utils/app_notifications.dart';
import 'package:ficshelf/core/widgets/m3e_surfaces.dart';
import 'package:ficshelf/injector.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

/// Popped back to the caller when a shelf is created from the edit sheet.
/// Update/delete refresh callers through Drift streams, so only creation
/// carries a result (the shelf-selection sheet auto-selects it).
typedef ShelfEditControllerState = ({
  GlobalKey<FormState> formKey,
  TextEditingController nameController,
  TextEditingController descriptionController,
  ValueNotifier<String?> selectedIcon,
  ValueNotifier<String?> selectedColor,
  bool isExisting,
  bool isDirty,
  ValueNotifier<bool> isWorking,
  VoidCallback save,
  Future<void> Function() delete,
});

ShelfEditControllerState useShelfEditController({String? shelfId}) {
  final context = useContext();
  final shelvesDao = getIt<ShelvesDao>();
  final scheme = M3ETheme.of(context).colorScheme;
  final typeScale = M3ETheme.of(context).typeScale;

  final formKey = useMemoized(GlobalKey<FormState>.new);
  final nameController = useTextEditingController();
  final descriptionController = useTextEditingController();
  final selectedIcon = useState<String?>(null);
  final selectedColor = useState<String?>(null);
  final isWorking = useState(false);
  final initial = useRef<(String, String, String?, String?)>(('', '', null, null));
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

  void save() {
    if (isWorking.value) return;
    if (formKey.currentState?.validate() != true) return;

    isWorking.value = true;
    () async {
      try {
        if (shelfId == null) {
          final created = await shelvesDao.createShelf(
            ShelfCompanion(
              name: Value(nameController.text),
              description: Value(
                descriptionController.text.isEmpty ? null : descriptionController.text,
              ),
              color: Value(selectedColor.value),
              icon: Value(selectedIcon.value),
            ),
          );
          if (context.mounted) {
            AppNotifications.showSuccess(context, 'Shelf created');
            Navigator.of(context).pop<Shelf>(created);
          }
        } else {
          await shelvesDao.updateShelf(
            ShelfCompanion(
              id: Value(shelfId),
              name: Value(nameController.text),
              description: Value(
                descriptionController.text.isEmpty ? null : descriptionController.text,
              ),
              color: Value(selectedColor.value),
              icon: Value(selectedIcon.value),
            ),
          );
          if (context.mounted) {
            AppNotifications.showSuccess(context, 'Shelf updated');
            Navigator.of(context).pop<Shelf>();
          }
        }
      } finally {
        isWorking.value = false;
      }
    }();
  }

  Future<void> delete() async {
    if (shelfId == null || isWorking.value) return;

    final confirmed = await M3EDialog.show<bool>(
      context,
      dialog: M3ESurface(
        child: M3EDialog(
          icon: const Icon(M3EIcons.delete_outline),
          title: 'Delete Shelf?',
          content: Text(
            'Are you sure you want to delete "${nameController.text}"? Fics on this shelf will not be deleted.',
            style: typeScale.bodyMedium,
          ),
          actions: [
            M3EButton.text(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            M3EButton.text(
              onPressed: () => Navigator.pop(context, true),
              decoration: M3EButtonDecoration(
                foregroundColor: WidgetStateProperty.all(scheme.error),
              ),
              child: const Text('Delete'),
            ),
          ],
        ),
      ),
    );

    if (confirmed != true || !context.mounted) return;

    isWorking.value = true;
    try {
      await shelvesDao.deleteShelf(shelfId);
      if (context.mounted) {
        AppNotifications.showSuccess(context, 'Shelf deleted');
        Navigator.of(context).pop<Shelf>();
      }
    } finally {
      isWorking.value = false;
    }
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
