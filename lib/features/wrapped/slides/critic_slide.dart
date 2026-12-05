import 'dart:math' as math;

import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/features/wrapped/widgets/cover_row.dart';
import 'package:ficshelf/features/wrapped/wrapped_slide.dart';
import 'package:ficshelf/features/wrapped/wrapped_stats.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

const _minimumRatings = 5;

class CriticSlide extends WrappedSlide {
  const new({
    required this.average,
    required this.ratingCount,
    required this.byStars,
    required this.fiveStar,
    required this.reviewCount,
    super.key,
  });

  final double average;
  final int ratingCount;
  final List<int> byStars;
  final List<Fic> fiveStar;
  final int reviewCount;

  static CriticSlide? from(WrappedStats stats) => stats.rated.length >= _minimumRatings
      ? CriticSlide(
          average: stats.averageStars!,
          ratingCount: stats.rated.length,
          byStars: stats.ratingsByStars,
          fiveStar: stats.fiveStar,
          reviewCount: stats.reviewCount,
        )
      : null;

  @override
  WrappedPalette get palette => WrappedPalette.cocoa;

  static const double _starSize = 26;
  static const double _histogramStarSize = 14;

  @override
  Widget build(BuildContext context) {
    final rounded = average.round();
    final busiest = byStars.reduce(math.max);
    const bold = TextStyle(fontWeight: FontWeight.w700);

    return Padding(
      padding: WrappedSlide.horizontalPadding,
      child: Column(
        mainAxisAlignment: .center,
        crossAxisAlignment: .stretch,
        spacing: WrappedSpace.gutter,
        children: [
          Column(
            crossAxisAlignment: .start,
            spacing: WrappedSpace.md,
            children: [
              Entrance(
                100,
                child: Text('The critic', style: WrappedText.label.copyWith(color: palette.accent)),
              ),
              Row(
                crossAxisAlignment: .end,
                spacing: WrappedSpace.lg,
                children: [
                  Entrance(
                    200,
                    kind: .pop,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 180),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          average.toStringAsFixed(1),
                          style: WrappedText.number(112)
                              .copyWith(height: 0.85, color: palette.accent),
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const .only(bottom: WrappedSpace.xxs),
                    child: Column(
                      crossAxisAlignment: .start,
                      spacing: WrappedSpace.xs,
                      children: [
                        Semantics(
                          label: '$rounded of 5 stars',
                          child: ExcludeSemantics(
                            child: Row(
                              spacing: WrappedSpace.hairline,
                              children: [
                                for (var i = 0; i < 5; i++)
                                  Entrance(
                                    350 + i * 60,
                                    kind: .pop,
                                    child: Icon(
                                      i < rounded
                                          ? M3EIcons.star_rounded
                                          : M3EIcons.star_outline_rounded,
                                      size: _starSize,
                                      color: palette.accent,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                        Text(
                          'average across ${plural(ratingCount, 'rating')}',
                          style: TextStyle(fontSize: 14, color: palette.muted),
                        ),
                      ],
                    ),
                  ).expanded(),
                ],
              ),
            ],
          ),
          Column(
            spacing: WrappedSpace.sm,
            children: [
              for (var stars = 5; stars >= 1; stars--)
                Semantics(
                  label: '$stars stars: ${byStars[stars - 1]}',
                  child: ExcludeSemantics(
                    child: Row(
                      spacing: WrappedSpace.md,
                      children: [
                        SizedBox(
                          width: 28,
                          child: Row(
                            children: [
                              Text(
                                '$stars',
                                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                              ),
                              Icon(
                                M3EIcons.star_rounded,
                                size: _histogramStarSize,
                                color: palette.foreground,
                              ),
                            ],
                          ),
                        ),
                        SizedBox(
                          height: 20,
                          child: FractionallySizedBox(
                            alignment: Alignment.centerLeft,
                            widthFactor: math.max(0.04, byStars[stars - 1] / busiest),
                            child: Entrance(
                              500 + (5 - stars) * 60,
                              kind: .growRight,
                              child: Container(
                                decoration: BoxDecoration(
                                  color: stars == 5
                                      ? palette.accent
                                      : palette.accent.alphaPercent(45),
                                  borderRadius: .circular(WrappedRadius.bar),
                                ),
                              ),
                            ),
                          ),
                        ).expanded(),
                        SizedBox(
                          width: 24,
                          child: Text(
                            '${byStars[stars - 1]}',
                            textAlign: .end,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          Entrance(
            900,
            child: Column(
              crossAxisAlignment: .start,
              spacing: WrappedSpace.md,
              children: [
                Text.rich(
                  TextSpan(
                    children: [
                      if (fiveStar.isEmpty)
                        const TextSpan(text: 'Not a single five-star fic. Tough crowd.')
                      else ...[
                        const TextSpan(text: 'Your five-star shelf, '),
                        TextSpan(text: plural(fiveStar.length, 'fic'), style: bold),
                        const TextSpan(text: ' long.'),
                      ],
                      if (reviewCount > 0) ...[
                        const TextSpan(text: ' You also wrote '),
                        TextSpan(text: plural(reviewCount, 'review'), style: bold),
                        const TextSpan(text: '.'),
                      ],
                    ],
                  ),
                  style: WrappedText.body,
                ),
                if (fiveStar.isNotEmpty) CoverRow(fics: fiveStar, color: palette.foreground),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
