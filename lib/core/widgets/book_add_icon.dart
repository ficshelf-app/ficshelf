import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class BookAddIcon extends StatelessWidget {
  const BookAddIcon({super.key, this.size, this.color, this.badgeBackgroundColor});

  final double? size;
  final Color? color;
  final Color? badgeBackgroundColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final iconTheme = IconTheme.of(context);
    final effectiveSize = size ?? iconTheme.size ?? 26.0;
    final effectiveColor = color ?? iconTheme.color ?? theme.colorScheme.onSurface;
    final effectiveBadgeBg = badgeBackgroundColor ?? theme.colorScheme.primaryContainer;

    final bookSize = effectiveSize * 0.90;
    final badgeIconSize = effectiveSize * 0.50;

    return SizedBox(
      width: effectiveSize,
      height: effectiveSize,
      child: Transform.translate(
        offset: Offset(effectiveSize * 0.07, 0),
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            Positioned(
              left: 0,
              top: effectiveSize * 0.02,
              child: Icon(M3EIcons.menu_book_rounded, size: bookSize, color: effectiveColor),
            ),
            Positioned(
              right: -effectiveSize * 0.08,
              bottom: -effectiveSize * 0.08,
              child: Container(
                padding: const EdgeInsets.all(1.5),
                decoration: BoxDecoration(color: effectiveBadgeBg, shape: BoxShape.circle),
                child: Icon(M3EIcons.add_rounded, size: badgeIconSize, color: effectiveColor),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
