import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/widgets/domain/fic_cover.dart';
import 'package:intl/intl.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

const double ficListCoverWidth = 36;

final _wordCountFormat = NumberFormat.compact();

/// A function, not a widget: [M3EList] reads `swipe` off the item it is handed.
M3EListItem buildFicListItem(
  Fic fic, {
  Key? coverKey,
  Widget? trailing,
  M3EListItemSwipe? swipe,
}) => M3EListItem(
  headline: fic.title,
  supportingText:
      'by ${fic.author} · ${_wordCountFormat.format(fic.words)} words · ${fic.readStatus.label}',
  leading: KeyedSubtree(
    key: coverKey,
    child: FicCover(fic: fic, width: ficListCoverWidth),
  ),
  trailing: trailing,
  swipe: swipe,
);
