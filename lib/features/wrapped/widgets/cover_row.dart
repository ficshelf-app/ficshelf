import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/widgets/domain/fic_cover.dart';
import 'package:ficshelf/features/wrapped/wrapped_tokens.dart';
import 'package:material_ui/material_ui.dart';

class CoverRow extends StatelessWidget {
  const new({required this.fics, required this.color, super.key});

  final List<Fic> fics;
  final Color color;

  static const double _minCoverWidth = 56;
  static const double _gap = WrappedSpace.sm;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final slots = ((constraints.maxWidth + _gap) / (_minCoverWidth + _gap)).floor();
      final width = (constraints.maxWidth - _gap * (slots - 1)) / slots;
      final overflow = fics.length > slots;
      final shown = overflow ? slots - 1 : fics.length;
      final hidden = fics.length - shown;

      return Row(
        spacing: _gap,
        children: [
          for (final fic in fics.take(shown))
            Semantics(
              label: fic.title,
              child: ExcludeSemantics(
                child: FicCover(fic: fic, width: width),
              ),
            ),
          if (overflow)
            Container(
              width: width,
              height: FicCover.heightFor(width),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: color.alphaPercent(12),
                borderRadius: .circular(FicCover.radiusFor(width)),
              ),
              child: Text(
                '+$hidden',
                semanticsLabel: 'and $hidden more',
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w500),
              ),
            ),
        ],
      );
    },
  );
}
