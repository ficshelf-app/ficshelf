import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:material_ui/material_ui.dart';

class TrashFicTile extends StatelessWidget {
  final Fic fic;
  final VoidCallback onRestore;
  final VoidCallback onPermanentDelete;

  const TrashFicTile({
    super.key,
    required this.fic,
    required this.onRestore,
    required this.onPermanentDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const .only(bottom: AppSpacing.sm, left: AppSpacing.lg, right: AppSpacing.lg),
      child: ListTile(
        title: Text(fic.title, maxLines: 2, overflow: .ellipsis).bold(),
        subtitle: Text('by ${fic.author}', maxLines: 1, overflow: .ellipsis),
        trailing: Row(
          mainAxisSize: .min,
          children: [
            IconButton(icon: const Icon(Icons.restore), tooltip: 'Restore', onPressed: onRestore),
            IconButton(
              icon: const Icon(Icons.delete_forever),
              tooltip: 'Permanently Delete',
              color: context.error,
              onPressed: onPermanentDelete,
            ),
          ],
        ),
      ),
    );
  }
}
