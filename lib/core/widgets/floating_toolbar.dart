import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

/// Bottom-bar action pill that slides in once [isReady].
///
/// Height-constrained like the shell bar: the toolbar's internal Align
/// otherwise stretches the bottomNavigationBar slot and centers the pill
/// vertically.
class FloatingToolbar extends StatelessWidget {
  const new({required this.actions, required this.isReady, super.key});
  final List<M3EToolbarAction> actions;
  final bool isReady;

  @override
  Widget build(BuildContext context) {
    return Padding(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.xl,
            0,
            AppSpacing.xl,
            MediaQuery.paddingOf(context).bottom + AppSpacing.sm,
          ),
          child: SizedBox(
            height: AppChrome.toolbarHeight,
            child: Align(
              alignment: .bottomCenter,
              child: M3EToolbar(labelMode: .always, actions: actions),
            ),
          ),
        )
        .animate(target: isReady ? 1 : 0)
        .fadeIn(begin: 0, duration: 220.ms)
        .slideY(begin: 1.2, end: 0, duration: 420.ms, curve: Curves.easeOutBack);
  }
}
