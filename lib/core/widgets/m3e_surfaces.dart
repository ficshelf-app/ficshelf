import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

/// Wraps modal sheet or [M3EDialog] content in a transparent [Material] so
/// text picks up the real default text style. M3E dialog/sheet chrome can be
/// built on plain `Container`s, so without this, text falls back to the
/// debug default (the yellow double-underline) and misses theming.
class M3ESurface extends StatelessWidget {
  const new({required this.child, super.key});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Material(type: MaterialType.transparency, child: child);
  }
}

/// Presents a Material 3 Expressive styled modal bottom sheet using Flutter's
/// standard modal bottom sheet with [isScrollControlled: true] to ensure
/// text inputs, soft keyboard insets, and scrolling are properly handled.
Future<T?> showM3EModalBottomSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool isDismissible = true,
  bool enableDrag = true,
  bool showDragHandle = true,
  bool useSafeArea = true,
  Color? backgroundColor,
}) {
  final scheme = M3ETheme.of(context).colorScheme;
  return showModalBottomSheet<T>(
    // design-ok: the app's single modal sheet entry point
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: useSafeArea,
    showDragHandle: showDragHandle,
    isDismissible: isDismissible,
    enableDrag: enableDrag,
    backgroundColor: backgroundColor ?? scheme.surfaceContainerLow,
    barrierColor: scheme.scrim.alphaPercent(32),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xxl)),
    ),
    constraints: const BoxConstraints(maxWidth: 640),
    builder: (sheetContext) => M3ESurface(
      child: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(sheetContext).bottom),
        child: builder(sheetContext),
      ),
    ),
  );
}
