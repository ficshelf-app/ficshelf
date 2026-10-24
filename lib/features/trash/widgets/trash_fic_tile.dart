import 'package:ficshelf/core/database/database.dart';
import 'package:intl/intl.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

final _wordCountFormat = NumberFormat.compact();

/// A function, not a widget: [M3EList] reads `swipe` off the item it is handed.
M3EListItem buildTrashFicItem(
  BuildContext context, {
  required Fic fic,
  required VoidCallback onRestore,
  required VoidCallback onPermanentDelete,
}) {
  final scheme = M3ETheme.of(context).colorScheme;

  return M3EListItem(
    headline: fic.title,
    supportingText:
        'by ${fic.author} · ${_wordCountFormat.format(fic.words)} words · ${fic.readStatus.label}',
    trailing: M3EIconButton(
      icon: const Icon(M3EIcons.restore_from_trash),
      tooltip: 'Restore',
      onPressed: onRestore,
      variant: .tonal,
    ),
    swipe: M3EListItemSwipe(
      mode: .reveal,
      leading: [
        M3EListSwipeAction(
          icon: const Icon(M3EIcons.restore_from_trash),
          onPressed: onRestore,
          isPrimary: true,
        ),
      ],
      trailing: [
        M3EListSwipeAction(
          icon: const Icon(M3EIcons.delete_forever),
          backgroundColor: scheme.error,
          foregroundColor: scheme.onError,
          onPressed: onPermanentDelete,
        ),
      ],
    ),
  );
}
