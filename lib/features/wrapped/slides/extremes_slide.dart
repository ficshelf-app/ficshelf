import 'dart:math' as math;

import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/widgets/domain/fic_cover.dart';
import 'package:ficshelf/features/wrapped/wrapped_slide.dart';
import 'package:intl/intl.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

const _minimumRatio = 2;
const _barHeight = 32.0;

class ExtremesSlide extends WrappedSlide {
  const new({required this.longest, required this.shortest, super.key});

  final Fic longest;
  final Fic shortest;

  static ExtremesSlide? from({required Fic? longest, required Fic? shortest}) =>
      longest != null && shortest != null && shortest.words * _minimumRatio <= longest.words
      ? ExtremesSlide(longest: longest, shortest: shortest)
      : null;

  @override
  WrappedPalette get palette => WrappedPalette.slate;

  @override
  Widget build(BuildContext context) {
    final format = NumberFormat.decimalPattern();
    final ratio = shortest.words / longest.words;

    return Padding(
      padding: WrappedSlide.horizontalPadding,
      child: Column(
        mainAxisAlignment: .center,
        crossAxisAlignment: .stretch,
        spacing: WrappedSpace.section,
        children: [
          Column(
            crossAxisAlignment: .start,
            spacing: WrappedSpace.sm,
            children: [
              Entrance(
                100,
                child: Text(
                  'Longest and shortest, drawn to scale',
                  style: WrappedText.label.copyWith(color: palette.accent),
                ),
              ),
              Entrance(
                250,
                child: Text.rich(
                  TextSpan(
                    text: 'Your ',
                    children: [
                      emphasised('marathon'),
                      const TextSpan(text: ', and your '),
                      emphasised('sprint'),
                      const TextSpan(text: '.'),
                    ],
                  ),
                  style: WrappedText.headline(46),
                ),
              ),
            ],
          ),
          Semantics(
            image: true,
            label:
                'Word counts drawn to scale: ${format.format(longest.words)} words '
                'against ${format.format(shortest.words)} words',
            child: ExcludeSemantics(
              child: LayoutBuilder(
                builder: (context, constraints) => Column(
                  crossAxisAlignment: .start,
                  spacing: WrappedSpace.gutter,
                  children: [
                    _FicBar(
                      fic: longest,
                      delayMs: 400,
                      palette: palette,
                      bar: Entrance(550, kind: .growRight, child: _bar(constraints.maxWidth)),
                    ),
                    _FicBar(
                      fic: shortest,
                      delayMs: 700,
                      palette: palette,
                      bar: Entrance(
                        900,
                        child: Row(
                          spacing: WrappedSpace.sm,
                          children: [
                            _bar(math.max(1, constraints.maxWidth * ratio)),
                            Row(
                              mainAxisSize: .min,
                              spacing: WrappedSpace.xxs,
                              children: [
                                Icon(
                                  M3EIcons.arrow_back_rounded,
                                  size: AppIconSize.sm,
                                  color: palette.accent,
                                ),
                                Text(
                                  "that's it",
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                    color: palette.accent,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Entrance(
            1100,
            child: Text.rich(
              TextSpan(
                children: [
                  const TextSpan(text: 'You could read '),
                  TextSpan(
                    text: shortest.title,
                    style: const TextStyle(fontStyle: FontStyle.italic),
                  ),
                  const TextSpan(text: ' '),
                  TextSpan(
                    text: plural(longest.words ~/ shortest.words, 'time'),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const TextSpan(text: ' before finishing '),
                  TextSpan(
                    text: longest.title,
                    style: const TextStyle(fontStyle: FontStyle.italic),
                  ),
                  const TextSpan(text: ' once.'),
                ],
              ),
              style: WrappedText.body,
            ),
          ),
        ],
      ),
    );
  }

  Widget _bar(double width) => Container(
    width: width,
    height: _barHeight,
    decoration: BoxDecoration(
      color: palette.accent,
      borderRadius: .circular(width < 8 ? 0 : WrappedRadius.bar),
    ),
  );
}

class _FicBar extends StatelessWidget {
  const new({required this.fic, required this.delayMs, required this.palette, required this.bar});

  final Fic fic;
  final int delayMs;
  final WrappedPalette palette;
  final Widget bar;

  @override
  Widget build(BuildContext context) {
    final chapters = fic.chapters;
    return Column(
      crossAxisAlignment: .start,
      spacing: WrappedSpace.md,
      children: [
        Entrance(
          delayMs,
          child: Row(
            spacing: WrappedSpace.lg,
            children: [
              FicCover(fic: fic, width: 48),
              Column(
                crossAxisAlignment: .start,
                spacing: WrappedSpace.hairline,
                children: [
                  Text(fic.title, maxLines: 2, overflow: .ellipsis, style: WrappedText.title(19)),
                  Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: NumberFormat.decimalPattern().format(fic.words),
                          style: TextStyle(fontWeight: FontWeight.w700, color: palette.foreground),
                        ),
                        TextSpan(
                          text: [
                            ' words',
                            if (chapters != null) plural(chapters, 'chapter'),
                          ].join(' · '),
                        ),
                      ],
                    ),
                    style: TextStyle(fontSize: 14, color: palette.muted),
                  ),
                ],
              ).expanded(),
            ],
          ),
        ),
        bar,
      ],
    );
  }
}
