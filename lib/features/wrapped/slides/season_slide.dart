import 'dart:math' as math;

import 'package:ficshelf/features/wrapped/wrapped_slide.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

const _minimumActiveMonths = 3;

class SeasonSlide extends WrappedSlide {
  const new({required this.year, required this.byMonth, super.key});

  final int year;
  final List<int> byMonth;

  static SeasonSlide? from({required int year, required List<int> byMonth}) =>
      byMonth.where((n) => n > 0).length >= _minimumActiveMonths
      ? SeasonSlide(year: year, byMonth: byMonth)
      : null;

  @override
  WrappedPalette get palette => WrappedPalette.surface;

  String _month(int index, [String pattern = 'MMMM']) =>
      DateFormat(pattern).format(DateTime(year, index + 1));

  @override
  Widget build(BuildContext context) {
    final peak = byMonth.reduce(math.max);
    final peakIndex = byMonth.indexOf(peak);
    final pace = peak / _median(byMonth.where((n) => n > 0).toList());
    final headlineTail = pace >= 2 ? 'a lot.' : 'your peak.';

    return Padding(
      padding: const .symmetric(horizontal: WrappedSpace.xxl),
      child: Column(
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
                  'Fics finished, by month',
                  style: WrappedText.label.copyWith(color: palette.muted),
                ),
              ),
              Entrance(
                250,
                child: Text.rich(
                  TextSpan(
                    text: '${_month(peakIndex)} was ',
                    children: [
                      TextSpan(
                        text: headlineTail,
                        style: TextStyle(color: palette.accent),
                      ),
                    ],
                  ),
                  style: WrappedText.serif(48).copyWith(height: 1),
                ),
              ),
            ],
          ),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final maxBar = math.max(0, constraints.maxHeight - 64);
                return Row(
                  crossAxisAlignment: .end,
                  spacing: WrappedSpace.xs,
                  children: [
                    for (final (i, n) in byMonth.indexed)
                      Expanded(
                        child: Semantics(
                          label: '${_month(i)}: $n',
                          child: ExcludeSemantics(
                            child: _MonthBar(
                              count: n,
                              letter: _month(i, 'MMMMM'),
                              height: maxBar * n / peak,
                              color: n == peak ? palette.accent : palette.foreground,
                              labelColor: palette.muted,
                              delayMs: 350 + i * 40,
                            ),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
          Entrance(
            1100,
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: plural(peak, 'fic'),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  TextSpan(text: ' in a single month, ${_paceText(pace)}'),
                  if (_quietText() case final quiet?) TextSpan(text: ' $quiet'),
                ],
              ),
              style: WrappedText.body,
            ),
          ),
        ],
      ),
    );
  }

  String _paceText(double pace) => switch (pace) {
    >= 3 => 'about ${pace.floor()} times your usual pace.',
    >= 2 => 'more than double your usual pace.',
    _ => 'your busiest stretch of the year.',
  };

  String? _quietText() {
    final low = byMonth.reduce(math.min);
    final months = [
      for (final (i, n) in byMonth.indexed)
        if (n == low) _month(i),
    ];
    if (months.length > 3) return null;
    final list = joinNames(months);
    if (low == 0) return 'You took $list off.';
    final count = plural(low, 'fic');
    return months.length == 1
        ? 'Your quietest month was $list, with $count.'
        : 'Your quietest months were $list, with $count each.';
  }
}

double _median(List<int> values) {
  final sorted = [...values]..sort();
  final mid = sorted.length ~/ 2;
  return sorted.length.isOdd ? sorted[mid].toDouble() : (sorted[mid - 1] + sorted[mid]) / 2;
}

class _MonthBar extends StatelessWidget {
  const new({
    required this.count,
    required this.letter,
    required this.height,
    required this.color,
    required this.labelColor,
    required this.delayMs,
  });

  final int count;
  final String letter;
  final double height;
  final Color color;
  final Color labelColor;
  final int delayMs;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisAlignment: .end,
    spacing: WrappedSpace.xs,
    children: [
      Entrance(
        delayMs + 350,
        child: Text(
          '$count',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: color),
        ),
      ),
      Entrance(
        delayMs,
        kind: .growUp,
        child: Container(
          height: height,
          decoration: BoxDecoration(
            color: color,
            borderRadius: const .vertical(
              top: .circular(WrappedRadius.chip),
              bottom: .circular(WrappedRadius.bar),
            ),
          ),
        ),
      ),
      Text(
        letter,
        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: labelColor),
      ),
    ],
  );
}
