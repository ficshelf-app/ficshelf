import 'dart:math' as math;

import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/features/wrapped/wrapped_slide.dart';
import 'package:material_ui/material_ui.dart';

const _minimumTimedFinishes = 5;

typedef _Chronotype = ({String article, String name, int from, int to, String quip});

const List<_Chronotype> _chronotypes = [
  (article: 'a', name: 'Night Owl', from: 23, to: 4, quip: 'Your alarm clock has questions.'),
  (
    article: 'an',
    name: 'Early Bird',
    from: 4,
    to: 9,
    quip: 'Done before most people find their keys.',
  ),
  (
    article: 'a',
    name: 'Daytime Reader',
    from: 9,
    to: 17,
    quip: "Reading on the clock? We won't tell.",
  ),
  (
    article: 'an',
    name: 'Evening Reader',
    from: 17,
    to: 23,
    quip: 'Dinner, then just one more chapter.',
  ),
];

bool _within(_Chronotype type, int hour) =>
    type.from < type.to ? hour >= type.from && hour < type.to : hour >= type.from || hour < type.to;

String _hourName(int hour) => '${(hour + 11) % 12 + 1}${hour < 12 ? 'am' : 'pm'}';

class ClockSlide extends WrappedSlide {
  const new({required this.byHour, required this.ficCount, super.key});

  final List<int> byHour;
  final int ficCount;

  static ClockSlide? from({required List<int> byHour, required int ficCount}) =>
      byHour.fold(0, (a, b) => a + b) >= _minimumTimedFinishes
      ? ClockSlide(byHour: byHour, ficCount: ficCount)
      : null;

  @override
  WrappedPalette get palette => WrappedPalette.charcoal;

  int _countIn(_Chronotype type) => [
    for (final (hour, n) in byHour.indexed)
      if (_within(type, hour)) n,
  ].fold(0, (a, b) => a + b);

  @override
  Widget build(BuildContext context) {
    final type = _chronotypes.reduce((a, b) => _countIn(b) > _countIn(a) ? b : a);
    final peakHour = byHour.indexOf(byHour.reduce(math.max));

    return Padding(
      padding: WrappedSlide.horizontalPadding,
      child: Column(
        mainAxisAlignment: .center,
        crossAxisAlignment: .start,
        spacing: WrappedSpace.xxl,
        children: [
          Column(
            crossAxisAlignment: .start,
            spacing: WrappedSpace.sm,
            children: [
              Entrance(
                100,
                child: Text(
                  'When you turn the last page',
                  style: WrappedText.label.copyWith(color: palette.muted),
                ),
              ),
              Entrance(
                250,
                child: Text.rich(
                  TextSpan(
                    text: "You're ${type.article} ",
                    children: [
                      TextSpan(
                        text: '${type.name}.',
                        style: TextStyle(color: palette.accent),
                      ),
                    ],
                  ),
                  style: WrappedText.serif(50).copyWith(height: 1),
                ),
              ),
            ],
          ),
          Flexible(
            child: Align(
              heightFactor: 1,
              child: Entrance(
                400,
                kind: .spin,
                child: Semantics(
                  image: true,
                  label: 'Fics finished by hour of day, peaking at ${_hourName(peakHour)}',
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: CustomPaint(
                      painter: _ClockPainter(
                        byHour: byHour,
                        highlight: (hour) => _within(type, hour),
                        palette: palette,
                        labelStyle: DefaultTextStyle.of(context).style,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Entrance(
            1100,
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: '${_countIn(type)} of your ${plural(ficCount, 'fic')}',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  TextSpan(
                    text:
                        ' ended between ${_hourName(type.from)} and ${_hourName(type.to)}. '
                        'Your peak hour: ',
                  ),
                  TextSpan(
                    text: _hourName(peakHour),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  TextSpan(text: '. ${type.quip}'),
                ],
              ),
              style: WrappedText.body,
            ),
          ),
        ],
      ),
    );
  }
}

class _ClockPainter extends CustomPainter {
  const new({
    required this.byHour,
    required this.highlight,
    required this.palette,
    required this.labelStyle,
  });

  final List<int> byHour;
  final bool Function(int hour) highlight;
  final WrappedPalette palette;
  final TextStyle labelStyle;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 320;
    final center = size.center(Offset.zero);
    final peak = byHour.reduce(math.max);
    final dim = palette.muted.alphaPercent(45);

    canvas.drawCircle(
      center,
      46 * scale,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5 * scale
        ..color = palette.muted.alphaPercent(25),
    );

    for (final (hour, n) in byHour.indexed) {
      final angle = hour / 24 * 2 * math.pi - math.pi / 2;
      final direction = Offset(math.cos(angle), math.sin(angle));
      final length = math.max(n / peak, 0.02) * 92;
      canvas.drawLine(
        center + direction * 56 * scale,
        center + direction * (56 + length) * scale,
        Paint()
          ..strokeWidth = 9 * scale
          ..strokeCap = StrokeCap.round
          ..color = highlight(hour) ? palette.accent : dim,
      );
    }

    for (final (label, offset) in [
      ('12a', const Offset(0, -28)),
      ('6a', const Offset(30, 0)),
      ('12p', const Offset(0, 28)),
      ('6p', const Offset(-30, 0)),
    ]) {
      final painter = TextPainter(
        text: TextSpan(
          text: label,
          style: labelStyle.copyWith(fontSize: 11 * scale, color: palette.muted),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      painter.paint(
        canvas,
        center + offset * scale - Offset(painter.width / 2, painter.height / 2),
      );
    }
  }

  @override
  bool shouldRepaint(_ClockPainter old) => old.byHour != byHour;
}
