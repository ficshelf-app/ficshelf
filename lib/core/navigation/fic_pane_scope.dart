import 'package:ficshelf/core/database/database.dart';
import 'package:material_ui/material_ui.dart';

/// When present, opening a fic selects it into a side pane instead of pushing Details.
class FicPaneScope extends InheritedWidget {
  const new({required this.selectedFicId, required this.onSelect, required super.child, super.key});

  final String? selectedFicId;
  final ValueChanged<Fic> onSelect;

  static FicPaneScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<FicPaneScope>();

  @override
  bool updateShouldNotify(FicPaneScope oldWidget) =>
      selectedFicId != oldWidget.selectedFicId || onSelect != oldWidget.onSelect;
}
