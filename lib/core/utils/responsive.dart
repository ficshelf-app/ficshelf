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
