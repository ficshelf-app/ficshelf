import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/features/wrapped/wrapped_slide.dart';
import 'package:ficshelf/features/wrapped/wrapped_stats.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

const _minimumShipFics = 3;
const _rowText = TextStyle(fontSize: 14);

TextSpan _splitName(String name) => switch (name.split(' ')) {
  [final first, ...final rest] when rest.isNotEmpty => TextSpan(
    children: [
      TextSpan(
        text: first,
        style: const TextStyle(fontWeight: FontWeight.w900),
      ),
      TextSpan(text: '\n${rest.join(' ')}'),
    ],
  ),
  _ => TextSpan(
    text: name,
    style: const TextStyle(fontWeight: FontWeight.w900),
  ),
};

class ShipSlide extends WrappedSlide {
  const new({
    required this.year,
    required this.pairings,
    required this.words,
    required this.share,
    super.key,
  });

  final int year;
  final List<Ranked> pairings;
  final int words;
  final double share;

  static ShipSlide? from(WrappedStats stats) {
    final top = stats.topPairings.firstOrNull;
    if (top == null || top.fics < _minimumShipFics) return null;
    final words = stats.withPairing(top.name).fold(0, (sum, fic) => sum + fic.words);
    return ShipSlide(
      year: stats.year,
      pairings: stats.topPairings.take(3).toList(),
      words: words,
      share: words / stats.wordsRead,
    );
  }

  @override
  WrappedPalette get palette => WrappedPalette.rust;

  @override
  Widget build(BuildContext context) {
    final [top, ...runnersUp] = pairings;
    final names = top.name.split('/').map((n) => n.trim()).toList();
    final share = shareOf(this.share);
    final wordText = words >= 1000000
        ? '${(words / 1000000).toStringAsFixed(1)} million words'
        : '${NumberFormat.decimalPattern().format(words)} words';

    return Padding(
      padding: WrappedSlide.horizontalPadding,
      child: Column(
        mainAxisAlignment: .center,
        crossAxisAlignment: .stretch,
        spacing: WrappedSpace.section,
        children: [
          Entrance(
            100,
            child: Text(
              'Your OTP of $year',
              style: WrappedText.label.copyWith(color: palette.accent),
            ),
          ),
          Semantics(
            label: top.name,
            child: ExcludeSemantics(
              child: Column(
                children: [
                  for (final (i, name) in names.indexed) ...[
                    if (i > 0)
                      Entrance(
                        500,
                        kind: .pop,
                        child: Text(
                          '/',
                          style: WrappedText.headline(140).copyWith(
                            height: 0.85,
                            fontWeight: FontWeight.w100,
                            color: palette.accent,
                          ),
                        ),
                      ),
                    Align(
                      alignment: i.isEven ? Alignment.centerRight : Alignment.centerLeft,
                      child: Entrance(
                        200,
                        kind: i.isEven ? .fromRight : .fromLeft,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text.rich(
                            _splitName(name),
                            textAlign: i.isEven ? .end : .start,
                            style: WrappedText.name(64)
                                .copyWith(height: 0.95, fontWeight: FontWeight.w200),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          Entrance(
            900,
            child: Column(
              crossAxisAlignment: .stretch,
              spacing: WrappedSpace.lg,
              children: [
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: '${plural(top.fics, 'fic')}. $wordText.',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      if (share != null)
                        TextSpan(
                          text:
                              ' ${share[0].toUpperCase()}${share.substring(1)} of everything you read this year '
                              'went to ${names.length == 2 ? 'these two' : 'them'}.',
                        ),
                    ],
                  ),
                  style: WrappedText.body,
                ),
                Column(
                  spacing: WrappedSpace.hairline,
                  children: [
                    for (final (i, pairing) in runnersUp.indexed)
                      Container(
                        padding: const .symmetric(
                          horizontal: WrappedSpace.lg,
                          vertical: WrappedSpace.md,
                        ),
                        decoration: BoxDecoration(
                          color: palette.foreground.alphaPercent(12),
                          borderRadius: groupedRadius(i, runnersUp.length),
                        ),
                        child: Row(
                          spacing: WrappedSpace.md,
                          children: [
                            Text('#${i + 2} ${pairing.name}', style: _rowText).expanded(),
                            Text(plural(pairing.fics, 'fic'), style: _rowText),
                          ],
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
