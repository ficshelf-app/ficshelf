import 'package:ficshelf/core/utils/run_confirmed_action.dart';
import 'package:material_ui/material_ui.dart';

class DiscardGuard extends StatelessWidget {
  const new({required this.isDirty, required this.child, super.key});
  final bool isDirty;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !isDirty,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final navigator = Navigator.of(context);
        if (await confirmDiscard(context) && navigator.mounted) navigator.pop();
      },
      child: child,
    );
  }
}
