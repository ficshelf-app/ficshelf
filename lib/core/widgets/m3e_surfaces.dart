import 'package:material_ui/material_ui.dart';

/// Wraps [M3EBottomSheet]/[M3EDialog] content in a transparent [Material] so
/// text picks up the real default text style. M3E's sheet/dialog chrome is
/// built on plain `Container`s, so without this, text falls back to the
/// debug default (the yellow double-underline) and misses theming.
class M3ESurface extends StatelessWidget {
  final Widget child;

  const M3ESurface({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Material(type: MaterialType.transparency, child: child);
  }
}
