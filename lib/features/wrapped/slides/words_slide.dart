import 'package:ficshelf/features/wrapped/wrapped_slide.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

typedef Yardstick = ({String title, int words, String quip});

const List<Yardstick> _yardsticks = [
  (title: 'The Great Gatsby', words: 47094, quip: 'Fitzgerald kept it short. You did not.'),
  (title: 'The Lord of the Rings', words: 481103, quip: 'Longer than the walk to Mordor.'),
  (title: 'War and Peace', words: 587287, quip: 'Tolstoy would like a word.'),
];

const _minimumRatio = 1.5;
const _maxDrawnBooks = 12;
const List<WrappedPalette> _cloths = [
  WrappedPalette.navyFoil,
  WrappedPalette.oxblood,
  WrappedPalette.forest,
];
const double _bookGap = 3;
const List<double> _offsets = [0, 8, 2, 12, 4, 10, 0, 6, 14, 3, 9, 1];

Yardstick? yardstickFor(int words) =>
    _yardsticks.where((y) => words / y.words >= _minimumRatio).lastOrNull;

class WordsSlide extends WrappedSlide {
  const new({required this.words, required this.ficCount, super.key});

  final int words;
  final int ficCount;

  @override
  WrappedPalette get palette => WrappedPalette.paper;

  @override
  Widget build(BuildContext context) {
    final format = NumberFormat.decimalPattern();
    final yardstick = yardstickFor(words);
    final ratio = yardstick == null ? 0.0 : words / yardstick.words;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return Padding(
      padding: WrappedSlide.horizontalPadding,
      child: Column(
        crossAxisAlignment: .start,
        spacing: WrappedSpace.gutter,
        children: [
          Column(
            crossAxisAlignment: .start,
            spacing: WrappedSpace.xxs,
            children: [
              const Entrance(100, child: Text('This year you finished', style: WrappedText.label)),
              Semantics(
                label: '${format.format(words)} words',
                child: ExcludeSemantics(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(begin: reduceMotion ? 1 : 0, end: 1),
                      duration: const Duration(milliseconds: 1100),
                      curve: Curves.easeOutCubic,
                      builder: (context, t, _) =>
                          Text(format.format((words * t).round()), style: WrappedText.number(64)),
                    ),
                  ),
                ),
              ),
              const Entrance(100, child: Text('words', style: WrappedText.label)),
            ],
          ),
          if (yardstick != null)
            Expanded(
              child: Row(
                crossAxisAlignment: .end,
                spacing: WrappedSpace.xl,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.bottomLeft,
                    child: _BookStack(title: yardstick.title, ratio: ratio),
                  ),
                  Flexible(
                    child: Entrance(
                      1100,
                      child: Column(
                        mainAxisSize: .min,
                        crossAxisAlignment: .start,
                        spacing: WrappedSpace.xs,
                        children: [
                          Text(
                            '${ratio.toStringAsFixed(1)}×',
                            style: WrappedText.number(56).copyWith(color: palette.accent),
                          ),
                          Text(
                            yardstick.title,
                            style: WrappedText.title(22)
                                .copyWith(fontWeight: const FontWeight(750)),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            )
          else
            const Spacer(),
          Entrance(
            1300,
            child: Text(
              yardstick?.quip ?? 'Across $ficCount fics, one chapter at a time.',
              style: WrappedText.body,
            ),
          ),
        ],
      ),
    );
  }
}

class _BookStack extends StatelessWidget {
  const new({required this.title, required this.ratio});

  final String title;
  final double ratio;

  @override
  Widget build(BuildContext context) {
    final whole = ratio.floor().clamp(0, _maxDrawnBooks);
    final hasSliver = whole < _maxDrawnBooks && ratio - ratio.floor() >= 0.1;
    final label = title.toUpperCase();

    Widget book(int i, {bool sliver = false}) {
      final cloth = _cloths[i % _cloths.length];
      final inset = _offsets[(sliver ? i - 1 : i) % _offsets.length];
      return Entrance(
        300 + i * 80,
        kind: .drop,
        child: Container(
          height: sliver ? 5 : 24,
          width: 156 - inset,
          margin: .only(left: inset, top: _bookGap),
          padding: const .only(left: WrappedSpace.sm),
          alignment: Alignment.centerLeft,
          decoration: BoxDecoration(
            color: cloth.background,
            borderRadius: .circular(sliver ? WrappedRadius.joint : WrappedRadius.bar),
          ),
          child: sliver
              ? null
              : Text(
                  label,
                  maxLines: 1,
                  overflow: .clip,
                  softWrap: false,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.4,
                    color: cloth.accent,
                  ),
                ),
        ),
      );
    }

    return Semantics(
      image: true,
      label: 'A stack of ${ratio.toStringAsFixed(1)} copies of $title',
      child: ExcludeSemantics(
        child: SizedBox(
          width: 170,
          child: Column(
            mainAxisSize: .min,
            crossAxisAlignment: .start,
            children: [
              if (hasSliver) book(whole, sliver: true),
              for (var i = whole - 1; i >= 0; i--) book(i),
            ],
          ),
        ),
      ),
    );
  }
}
