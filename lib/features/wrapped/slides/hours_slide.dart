import 'dart:math' as math;

import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/features/wrapped/wrapped_slide.dart';
import 'package:material_ui/material_ui.dart';

const _maxDots = 28;

class HoursSlide extends WrappedSlide {
  const new({required this.hours, super.key});

  final int hours;

  static HoursSlide? from(int hours) => hours >= 1 ? HoursSlide(hours: hours) : null;

  @override
  WrappedPalette get palette => WrappedPalette.oxblood;

  @override
  Widget build(BuildContext context) {
    final countWeeks = hours / 24 > _maxDots;
    final unitHours = countWeeks ? 24 * 7 : 24;
    final units = hours / unitHours;

    return Padding(
      padding: WrappedSlide.horizontalPadding,
      child: Column(
        mainAxisAlignment: .center,
        crossAxisAlignment: .start,
        spacing: WrappedSpace.section,
        children: [
          Column(
            crossAxisAlignment: .start,
            spacing: WrappedSpace.xxs,
            children: [
              const Entrance(100, child: Text("That's roughly", style: WrappedText.label)),
              Entrance(
                200,
                kind: .pop,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    '$hours',
                    style: WrappedText.number(148).copyWith(color: palette.accent),
                  ),
                ),
              ),
              Entrance(
                350,
                child: Text(
                  hours == 1 ? 'hour of reading' : 'hours of reading',
                  style: WrappedText.label,
                ),
              ),
            ],
          ),
          if (units >= 1)
            Semantics(
              image: true,
              label: countWeeks
                  ? '${units.toStringAsFixed(1)} weeks'
                  : '${units.toStringAsFixed(1)} days',
              child: ExcludeSemantics(
                child: GridView.count(
                  crossAxisCount: 7,
                  mainAxisSpacing: WrappedSpace.md,
                  crossAxisSpacing: WrappedSpace.md,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  children: [
                    for (var i = 0; i < units.ceil(); i++)
                      Entrance(
                        500 + i * 45,
                        kind: .pop,
                        child: CustomPaint(
                          painter: _DotPainter(
                            fill: (units - i).clamp(0, 1).toDouble(),
                            color: palette.accent,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          Entrance(
            1200,
            child: Column(
              crossAxisAlignment: .start,
              spacing: WrappedSpace.md,
              children: [
                Text.rich(
                  TextSpan(
                    children: [
                      emphasised(_backToBack(hours, unitHours), color: palette.accent),
                      const TextSpan(text: ',\nback to back.'),
                    ],
                  ),
                  style: WrappedText.headline(30).copyWith(height: 1.12),
                ),
                Text(
                  'Estimated at 250 words a minute, an average adult reading pace.',
                  style: WrappedText.footnote.copyWith(color: palette.muted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

String _backToBack(int hours, int unitHours) {
  final whole = hours ~/ unitHours;
  final rest = hours % unitHours;
  if (whole == 0) return plural(hours, 'hour');
  final (big, small, smallHours) = unitHours == 24 ? ('day', 'hour', 1) : ('week', 'day', 24);
  final remainder = rest ~/ smallHours;
  return remainder == 0
      ? plural(whole, big)
      : '${plural(whole, big)} and ${plural(remainder, small)}';
}

class _DotPainter extends CustomPainter {
  const new({required this.fill, required this.color});

  final double fill;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas
      ..drawArc(rect, -math.pi / 2, 2 * math.pi * fill, true, Paint()..color = color)
      ..drawOval(
        rect.deflate(1),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = color.alphaPercent(50),
      );
  }

  @override
  bool shouldRepaint(_DotPainter old) => old.fill != fill || old.color != color;
}
