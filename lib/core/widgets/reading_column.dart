import 'dart:math';

import 'package:material_ui/material_ui.dart';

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

/// Centers [slivers] in a [maxWidth] column while the scroll view keeps its full width.
class SliverReadingColumn extends StatelessWidget {
  const new({required this.slivers, this.maxWidth = 840, super.key});

  final List<Widget> slivers;
  final double maxWidth;

  @override
  Widget build(BuildContext context) => SliverLayoutBuilder(
    builder: (context, constraints) => SliverPadding(
      padding: .symmetric(horizontal: max(0, (constraints.crossAxisExtent - maxWidth) / 2)),
      sliver: SliverMainAxisGroup(slivers: slivers),
    ),
  );
}
