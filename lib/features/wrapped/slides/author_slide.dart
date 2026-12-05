import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/widgets/domain/fic_cover.dart';
import 'package:ficshelf/features/wrapped/wrapped_slide.dart';
import 'package:ficshelf/features/wrapped/wrapped_stats.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

const _minimumAuthorFics = 2;
const _columns = 3;
const _shown = 6;

String _shortWords(int words) =>
    words >= 10000 ? '${(words / 1000).round()}k' : '${(words / 1000).toStringAsFixed(1)}k';

class AuthorSlide extends WrappedSlide {
  const new({required this.author, required this.share, super.key});

  final AuthorOfYear author;
  final double share;

  static AuthorSlide? from(WrappedStats stats) => switch (stats.authorOfYear) {
    final author? when author.fics.length >= _minimumAuthorFics => AuthorSlide(
      author: author,
      share: author.words / stats.wordsRead,
    ),
    _ => null,
  };

  @override
  WrappedPalette get palette => WrappedPalette.sage;

  @override
  Widget build(BuildContext context) {
    final percent = (share * 100).round();
    final fics = [...author.fics]..sort((a, b) => b.words.compareTo(a.words));

    return Padding(
      padding: WrappedSlide.horizontalPadding,
      child: Column(
        crossAxisAlignment: .stretch,
        spacing: WrappedSpace.xl,
        children: [
          Column(
            crossAxisAlignment: .start,
            spacing: WrappedSpace.sm,
            children: [
              Entrance(
                100,
                child: Text(
                  'Your author of the year',
                  style: WrappedText.label.copyWith(color: palette.accent),
                ),
              ),
              Entrance(
                200,
                kind: .pop,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(author.name, style: WrappedText.serif(50).copyWith(height: 1)),
                ),
              ),
            ],
          ),
          Entrance(
            400,
            child: Column(
              crossAxisAlignment: .stretch,
              spacing: WrappedSpace.md,
              children: [
                Row(
                  crossAxisAlignment: .baseline,
                  textBaseline: .alphabetic,
                  spacing: WrappedSpace.sm,
                  children: [
                    Text(
                      NumberFormat.decimalPattern().format(author.words),
                      style: WrappedText.number(56),
                    ),
                    const Text(
                      'words',
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.w500),
                    ),
                  ],
                ),
                ExcludeSemantics(
                  child: Container(
                    height: 16,
                    alignment: Alignment.centerLeft,
                    decoration: BoxDecoration(
                      color: palette.foreground.alphaPercent(14),
                      borderRadius: .circular(WrappedRadius.pill),
                    ),
                    child: FractionallySizedBox(
                      widthFactor: share.clamp(0.02, 1),
                      child: Entrance(
                        500,
                        kind: .growRight,
                        child: Container(
                          decoration: BoxDecoration(
                            color: palette.accent,
                            borderRadius: .circular(WrappedRadius.pill),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Text(
                  '${percent < 1 ? 'Under 1' : '$percent'}% of everything you read this year, '
                  'across ${plural(author.fics.length, 'fic')}.',
                  style: const TextStyle(fontSize: 15),
                ),
              ],
            ),
          ),
          Column(
            spacing: WrappedSpace.lg,
            children: [
              for (var row = 0; row * _columns < fics.length && row * _columns < _shown; row++)
                Row(
                  crossAxisAlignment: .start,
                  spacing: WrappedSpace.md,
                  children: [
                    for (var i = row * _columns; i < (row + 1) * _columns; i++)
                      Align(
                        alignment: Alignment.topLeft,
                        child: i < fics.length
                            ? Entrance(600 + i * 80, child: _CoverWithWords(fic: fics[i]))
                            : null,
                      ).expanded(),
                  ],
                ),
            ],
          ).expanded(),
          const Entrance(
            1200,
            child: Text('Maybe leave them a comment?', style: TextStyle(fontSize: 17, height: 1.4)),
          ),
        ],
      ),
    );
  }
}

class _CoverWithWords extends StatelessWidget {
  const new({required this.fic});

  final Fic fic;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '${fic.title}, ${NumberFormat.decimalPattern().format(fic.words)} words',
    child: ExcludeSemantics(
      child: Column(
        crossAxisAlignment: .start,
        spacing: WrappedSpace.xs,
        children: [
          FicCover(fic: fic, width: 88),
          Text(
            '${_shortWords(fic.words)} words',
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    ),
  );
}
