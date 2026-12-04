// PROTOTYPE (branch prototype/responsive-layout): responsive layout building blocks.
// Rail from 600dp, list–detail / multi-column pages from 840dp, expanded rail from 1200dp.
import 'package:material_ui/material_ui.dart';

/// M3 window size classes.
enum WindowClass { compact, medium, expanded, large }

WindowClass windowClassOf(BuildContext context) => switch (MediaQuery.sizeOf(context).width) {
  < 600 => .compact,
  < 840 => .medium,
  < 1200 => .expanded,
  _ => .large,
};

bool showsRail(BuildContext context) => windowClassOf(context) != .compact;

bool isWide(BuildContext context) => windowClassOf(context).index >= WindowClass.expanded.index;

class ReadingColumn extends StatelessWidget {
  const new({required this.child, this.maxWidth = 840, super.key});
  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) => Align(
    alignment: .topCenter,
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: child,
    ),
  );
}

/// When present, opening a fic selects it into a side pane instead of pushing Details.
class FicPaneScope extends InheritedWidget {
  const new({required this.onSelect, required super.child, super.key});
  final ValueChanged<String> onSelect;

  static FicPaneScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<FicPaneScope>();

  @override
  bool updateShouldNotify(FicPaneScope oldWidget) => false;
}
