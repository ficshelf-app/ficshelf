import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/is_web_desktop.dart';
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
        child: Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            color: context.surface,
            borderRadius: .circular(24),
            border: Border.all(color: context.outlineVariant.alphaPercent(50)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.alphaPercent(10),
                blurRadius: 16,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: context.primary,
              borderRadius: .circular(16),
              boxShadow: [
                BoxShadow(
                  color: context.primary.alphaPercent(40),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Icon(Icons.keyboard_arrow_up_rounded, color: context.onPrimary),
          ).toCenter(),
        ).onTap(onPressed).paddingOnly(bottom: kIsWebDesktop ? 76 : 102, right: 16),
      ),
    );
  }
}
