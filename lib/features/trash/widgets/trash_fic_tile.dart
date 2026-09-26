import 'package:ficshelf/core/database/database.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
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
    final scheme = M3ETheme.of(context).colorScheme;
    final typeScale = M3ETheme.of(context).typeScale;

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: .start,
            children: [
              Text(
                fic.title,
                style: typeScale.bodyMedium.copyWith(fontWeight: .bold),
                maxLines: 2,
                overflow: .ellipsis,
              ),
              Text(
                'by ${fic.author}',
                style: typeScale.bodySmall.copyWith(color: scheme.onSurfaceVariant),
                maxLines: 1,
                overflow: .ellipsis,
              ),
            ],
          ),
        ),
        M3EIconButton(
          icon: const Icon(M3EIcons.restore_from_trash),
          tooltip: 'Restore',
          onPressed: onRestore,
          variant: .standard,
        ),
        M3EIconButton(
          icon: Icon(M3EIcons.delete_forever, color: scheme.error),
          tooltip: 'Permanently Delete',
          onPressed: onPermanentDelete,
          variant: .standard,
        ),
      ],
    );
  }
}
