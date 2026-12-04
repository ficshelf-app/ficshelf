import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/database/shelves_dao.dart';
import 'package:ficshelf/core/widgets/domain/shelf_selection_sheet.dart';
import 'package:ficshelf/core/widgets/m3e_surfaces.dart';
import 'package:ficshelf/features/shelves/shelf_edit_sheet.dart';
import 'package:ficshelf/injector.dart';
import 'package:material_ui/material_ui.dart';

Future<void> editFicShelves(BuildContext context, String ficId, List<Shelf> current) async {
  final selected = await showM3EModalBottomSheet<List<String>>(
    context: context,
    builder: (_) => ShelfSelectionSheet(
      initialSelectedShelfIds: current.map((s) => s.id).toList(),
      onCreateShelf: ShelfEditSheet.show,
    ),
  );
  if (selected != null) {
    await getIt<ShelvesDao>().setFicShelves(ficId, selected);
  }
}
