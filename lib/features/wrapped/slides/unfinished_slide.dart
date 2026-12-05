import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/features/wrapped/widgets/cover_row.dart';
import 'package:ficshelf/features/wrapped/wrapped_slide.dart';
import 'package:ficshelf/features/wrapped/wrapped_stats.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_ui/material_ui.dart';

class UnfinishedSlide extends WrappedSlide {
  const new({
    required this.abandonedCount,
    required this.abandonPoint,
    required this.caughtUpWips,
    super.key,
  });

  final int abandonedCount;
  final double? abandonPoint;
  final List<Fic> caughtUpWips;

  static UnfinishedSlide? from(WrappedStats stats) =>
      stats.abandoned.isEmpty && stats.caughtUpWips.isEmpty
      ? null
      : UnfinishedSlide(
          abandonedCount: stats.abandoned.length,
          abandonPoint: stats.averageAbandonPoint,
          caughtUpWips: stats.caughtUpWips,
        );

  @override
  WrappedPalette get palette => WrappedPalette.blush;

  @override
  Widget build(BuildContext context) {
    const bold = TextStyle(fontWeight: FontWeight.w700);
    final label = WrappedText.label.copyWith(color: palette.accent);
    final abandonPoint = this.abandonPoint;

    return Padding(
      padding: WrappedSlide.horizontalPadding,
      child: Column(
        mainAxisAlignment: .center,
        crossAxisAlignment: .stretch,
        spacing: WrappedSpace.sectionLarge,
        children: [
          Column(
            crossAxisAlignment: .stretch,
            spacing: WrappedSpace.lg,
            children: [
              Entrance(100, child: Text('Unfinished business', style: label)),
              Entrance(
                250,
                child: Text.rich(
                  abandonedCount == 0
                      ? TextSpan(
                          text: "You didn't walk away from ",
                          children: [emphasised('a single fic.', color: palette.accent)],
                        )
                      : TextSpan(
                          text: 'You walked away from ',
                          children: [
                            emphasised('${plural(abandonedCount, 'fic')}.', color: palette.accent),
                          ],
                        ),
                  style: WrappedText.headline(46),
                ),
              ),
              if (abandonPoint != null) ...[
                Padding(
                  padding: const .only(top: WrappedSpace.sm, bottom: WrappedSpace.lg),
                  child: _CrackedBar(value: abandonPoint, palette: palette),
                ),
                Entrance(
                  700,
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: abandonedCount == 1 ? 'You bailed ' : 'On average you bailed ',
                        ),
                        TextSpan(
                          text: '${(abandonPoint * 100).round()}% of the way in',
                          style: bold,
                        ),
                        const TextSpan(text: '. No regrets. Mostly.'),
                      ],
                    ),
                    style: WrappedText.body,
                  ),
                ),
              ],
            ],
          ),
          if (caughtUpWips.isNotEmpty)
            Entrance(
              1000,
              child: Column(
                crossAxisAlignment: .start,
                spacing: WrappedSpace.md,
                children: [
                  Text('Still waiting on', style: label),
                  CoverRow(fics: caughtUpWips, color: palette.foreground),
                  Text.rich(
                    TextSpan(
                      children: [
                        const TextSpan(text: "You're caught up on "),
                        TextSpan(text: plural(caughtUpWips.length, 'WIP'), style: bold),
                        TextSpan(
                          text: caughtUpWips.length == 1
                              ? '. Its author owes you a chapter.'
                              : '. Their authors owe you a chapter.',
                        ),
                      ],
                    ),
                    style: WrappedText.body,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _CrackedBar extends StatelessWidget {
  const new({required this.value, required this.palette});

  final double value;
  final WrappedPalette palette;

  @override
  Widget build(BuildContext context) {
    final bar = ExcludeSemantics(
      child: Container(
        height: 20,
        alignment: Alignment.centerLeft,
        decoration: BoxDecoration(
          color: palette.foreground.alphaPercent(14),
          borderRadius: .circular(WrappedRadius.pill),
        ),
        child: FractionallySizedBox(
          widthFactor: value.clamp(0.04, 1),
          child: Entrance(
            400,
            kind: .growRight,
            child: Container(
              decoration: BoxDecoration(
                color: WrappedPalette.oxblood.background,
                borderRadius: .circular(WrappedRadius.pill),
              ),
            ),
          ),
        ),
      ),
    );
    if (MediaQuery.disableAnimationsOf(context)) return bar;
    return bar
        .animate(delay: const Duration(milliseconds: 1080))
        .rotate(
          end: -2.5 / 360,
          alignment: Alignment.centerLeft,
          duration: const Duration(milliseconds: 720),
          curve: Curves.easeIn,
        )
        .fade(begin: 1, end: 0.45, duration: const Duration(milliseconds: 720));
  }
}
