import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/widgets/domain/fic_cover.dart';
import 'package:ficshelf/features/wrapped/wrapped_slide.dart';
import 'package:ficshelf/features/wrapped/wrapped_stats.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

const _minimumSlowBurn = Duration(days: 7);
const WrappedPalette _slowCard = WrappedPalette.sage;
const WrappedPalette _fastCard = WrappedPalette.forestDeep;
const double _dotSize = 12;
const double _timelineThickness = 4;

(int, String) _span(Duration wait) => switch (wait) {
  Duration(inHours: < 1) => (wait.inMinutes, 'minute'),
  Duration(inHours: < 48) => (wait.inHours, 'hour'),
  _ => (wait.inDays, 'day'),
};

class PatienceSlide extends WrappedSlide {
  const new({required this.slowBurn, required this.speedrun, super.key});

  final Wait slowBurn;
  final Wait speedrun;

  static PatienceSlide? from(List<Wait> waits) =>
      waits.length >= 2 && waits.last.wait >= _minimumSlowBurn
      ? PatienceSlide(slowBurn: waits.last, speedrun: waits.first)
      : null;

  @override
  WrappedPalette get palette => WrappedPalette.forest;

  @override
  Widget build(BuildContext context) {
    final format = NumberFormat.decimalPattern();
    final date = DateFormat.yMMMd();
    final slow = slowBurn.fic;
    final fast = speedrun.fic;
    final (fastAmount, fastUnit) = _span(speedrun.wait);
    final wordsPerMinute = (fast.words / speedrun.wait.inMinutes).round();

    return Padding(
      padding: const .symmetric(horizontal: WrappedSpace.xxl),
      child: Column(
        mainAxisAlignment: .center,
        crossAxisAlignment: .stretch,
        spacing: WrappedSpace.lg,
        children: [
          Entrance(
            100,
            child: Padding(
              padding: const .fromLTRB(WrappedSpace.xxs, 0, WrappedSpace.xxs, WrappedSpace.sm),
              child: Text.rich(
                TextSpan(
                  text: 'Some fics wait. ',
                  children: [emphasised("Some don't.", color: palette.accent)],
                ),
                style: WrappedText.headline(42),
              ),
            ),
          ),
          Entrance(
            250,
            kind: .fromLeft,
            child: _WaitCard(
              fic: slow,
              palette: _slowCard,
              label: 'The slow burn',
              amount: format.format(slowBurn.wait.inDays),
              unit: 'days on your shelf',
              footer: Column(
                spacing: WrappedSpace.md,
                children: [
                  ExcludeSemantics(
                    child: Row(
                      children: [
                        const _Dot(),
                        Entrance(
                          500,
                          kind: .growRight,
                          child: Container(height: _timelineThickness, color: _slowCard.accent),
                        ).expanded(),
                        const Entrance(950, kind: .pop, child: _Dot()),
                      ],
                    ),
                  ),
                  DefaultTextStyle.merge(
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: _slowCard.muted,
                    ),
                    child: Row(
                      mainAxisAlignment: .spaceBetween,
                      children: [
                        Text('Added ${date.format(slow.addedAt.toLocal())}'),
                        Text('Finished ${date.format(slow.finishedAt!.toLocal())}'),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          Entrance(
            800,
            kind: .fromRight,
            child: _WaitCard(
              fic: fast,
              palette: _fastCard,
              label: 'The speedrun',
              amount: format.format(fastAmount),
              unit: '${fastAmount == 1 ? fastUnit : '${fastUnit}s'} from add to finish',
              footer: Text(
                '${plural(fast.words, 'word')} in ${plural(fastAmount, fastUnit)}, '
                'about ${plural(wordsPerMinute, 'word')} a minute'
                '${speedrun.wait.inHours >= 1 ? ' around the clock' : ''}.',
                style: TextStyle(fontSize: 15, height: 1.4, color: _fastCard.muted),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) => Container(
    width: _dotSize,
    height: _dotSize,
    decoration: BoxDecoration(color: _slowCard.accent, shape: BoxShape.circle),
  );
}

class _WaitCard extends StatelessWidget {
  const new({
    required this.fic,
    required this.palette,
    required this.label,
    required this.amount,
    required this.unit,
    required this.footer,
  });

  final Fic fic;
  final WrappedPalette palette;
  final String label;
  final String amount;
  final String unit;
  final Widget footer;

  @override
  Widget build(BuildContext context) => Container(
    padding: const .all(WrappedSpace.xl),
    decoration: BoxDecoration(
      color: palette.background,
      borderRadius: .circular(WrappedRadius.card),
    ),
    child: DefaultTextStyle.merge(
      style: TextStyle(color: palette.foreground),
      child: Column(
        crossAxisAlignment: .stretch,
        spacing: WrappedSpace.md,
        children: [
          Row(
            crossAxisAlignment: .start,
            spacing: WrappedSpace.lg,
            children: [
              FicCover(fic: fic, width: 64),
              Column(
                crossAxisAlignment: .start,
                spacing: WrappedSpace.xxs,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      color: palette.accent,
                    ),
                  ),
                  Wrap(
                    crossAxisAlignment: .end,
                    spacing: WrappedSpace.sm,
                    children: [
                      Text(amount, style: WrappedText.number(48)),
                      Text(unit, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
                    ],
                  ),
                  Text(fic.title, maxLines: 2, overflow: .ellipsis, style: WrappedText.title(18)),
                ],
              ).expanded(),
            ],
          ),
          footer,
        ],
      ),
    ),
  );
}
