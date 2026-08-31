import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/utils/is_web_desktop.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class LibraryScrollToTopFab extends StatelessWidget {
  final bool visible;
  final VoidCallback onPressed;

  const LibraryScrollToTopFab({super.key, required this.visible, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return AnimatedSlide(
      duration: const Duration(milliseconds: 300),
      offset: visible ? Offset.zero : const Offset(0, 0.5),
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 300),
        opacity: visible ? 1 : 0,
        child: M3EFab(
          icon: const Icon(M3EIcons.arrow_upward_rounded),
          color: .secondary,
          onPressed: onPressed,
          tooltip: 'Back to top',
          size: .small,
        ).paddingOnly(bottom: kIsWebDesktop ? 60 : 80 + AppSpacing.sm, right: 16),
      ),
    );
  }
}
