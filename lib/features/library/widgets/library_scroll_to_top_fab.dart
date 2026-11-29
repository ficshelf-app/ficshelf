import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class LibraryScrollToTopFab extends HookWidget {
  const new({required this.visible, required this.onPressed, super.key});
  final ValueListenable<bool> visible;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final isVisible = useValueListenable(visible);
    final mediaBottom = MediaQuery.paddingOf(context).bottom;
    final viewBottom = MediaQueryData.fromView(View.of(context)).padding.bottom;
    final safeBottom = mediaBottom > 0 ? mediaBottom : viewBottom;

    return AnimatedSlide(
      duration: AppMotion.medium,
      offset: isVisible ? Offset.zero : const Offset(0, 0.5),
      child: AnimatedOpacity(
        duration: AppMotion.medium,
        opacity: isVisible ? 1 : 0,
        child:
            M3EFab(
              icon: const Icon(M3EIcons.arrow_upward_rounded),
              color: .secondary,
              onPressed: onPressed,
              tooltip: 'Back to top',
              size: .small,
            )
            // Positioned 6px above the shell's regular FAB (56dp) in ShellBottomBar:
            // The shell bar is 64dp high with CrossAxisAlignment.center, so the 56dp
            // main FAB sits 4dp above the bar's bottom.
            // mainFabHeight (56) + gap (6) + shellBottomPadding (AppSpacing.md = 12)
            // + shellRowOffset (4) - endFloatMargin (kFloatingActionButtonMargin = 16) = 62dp.
            // We also add safeBottom because the outer tabs scaffold consumes
            // padding.bottom for its body, while ShellBottomBar adds padding.bottom.
            // Right padding (16dp) + endFloat margin (16dp) = 32dp, which centers
            // this 40dp small FAB over the 56dp main FAB (right padding 24dp).
            .paddingOnly(
              bottom: 62 + safeBottom, // design-ok: aligned to ShellBottomBar FAB (see above)
              right: 16, // design-ok: aligned to ShellBottomBar FAB (see above)
            ),
      ),
    );
  }
}
