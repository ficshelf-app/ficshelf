import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/widgets/domain/fic_cover.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

const double ficListCoverWidth = 36;

/// A function, not a widget: [M3EList] reads `swipe` off the item it is handed.
M3EListItem buildFicListItem(
  Fic fic, {
  String? supportingText,
  Widget? trailing,
  M3EListItemSwipe? swipe,
}) => M3EListItem(
  headline: fic.title,
  supportingText: supportingText ?? fic.author,
  leading: FicCover(fic: fic, width: ficListCoverWidth),
  trailing: trailing,
  swipe: swipe,
);
