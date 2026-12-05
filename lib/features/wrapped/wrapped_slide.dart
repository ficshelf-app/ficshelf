import 'package:ficshelf/features/wrapped/wrapped_tokens.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

export 'package:ficshelf/features/wrapped/wrapped_tokens.dart';

abstract final class WrappedText {
  static const label = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.w500,
    fontVariations: [FontVariation('opsz', 18)],
  );
  static const body = TextStyle(
    fontSize: 17,
    height: 1.45,
    fontVariations: [FontVariation('opsz', 17)],
  );
  static const footnote = TextStyle(
    fontSize: 13,
    height: 1.4,
    fontVariations: [FontVariation('opsz', 13)],
  );

  static const heavy = FontWeight(850);

  static TextStyle headline(double size) =>
      _sized(size, height: 1.02, weight: FontWeight.w300, tracking: -0.025);

  static TextStyle name(double size) => _sized(size, height: 1, weight: heavy, tracking: -0.03);

  static TextStyle title(double size) =>
      _sized(size, height: 1.15, weight: FontWeight.w700, tracking: -0.01);

  static TextStyle _sized(
    double size, {
    required double height,
    required FontWeight weight,
    required double tracking,
  }) => TextStyle(
    fontSize: size,
    height: height,
    fontWeight: weight,
    letterSpacing: tracking * size,
    fontVariations: [FontVariation('opsz', size.clamp(8, 144))],
  );

  static TextStyle number(double size) => TextStyle(
    fontSize: size,
    height: 0.95,
    fontWeight: FontWeight.w900,
    fontVariations: [FontVariation('opsz', size.clamp(8, 144))],
    fontFeatures: const [FontFeature.tabularFigures()],
  );
}

abstract class WrappedSlide extends StatelessWidget {
  const new({super.key});

  WrappedPalette get palette;

  static const horizontalPadding = EdgeInsets.symmetric(horizontal: WrappedSpace.gutter);
}

TextSpan emphasised(String text, {Color? color}) => TextSpan(
  text: text,
  style: TextStyle(fontWeight: WrappedText.heavy, color: color),
);

String plural(int n, String unit) =>
    '${NumberFormat.decimalPattern().format(n)} ${n == 1 ? unit : '${unit}s'}';

String joinNames(List<String> names) => switch (names) {
  [final only] => only,
  [...final rest, final last] => '${rest.join(', ')} and $last',
  [] => '',
};

String? shareOf(double share) {
  if (share > 0.55) return 'more than half';
  if (share < 0.15) return null;
  const fractions = [(1 / 2, 'half'), (1 / 3, 'a third'), (1 / 4, 'a quarter'), (1 / 5, 'a fifth')];
  final (_, name) = fractions.reduce(
    (a, b) => (a.$1 - share).abs() <= (b.$1 - share).abs() ? a : b,
  );
  return 'about $name';
}

BorderRadius groupedRadius(int index, int count) {
  double corner(bool outer) => outer ? WrappedRadius.group : WrappedRadius.joint;
  return .vertical(
    top: .circular(corner(index == 0)),
    bottom: .circular(corner(index == count - 1)),
  );
}

enum EntranceKind { rise, pop, drop, growUp, growRight, fromLeft, fromRight, spin }

class Entrance extends StatelessWidget {
  const new(this.delayMs, {required this.child, this.kind = EntranceKind.rise, super.key});

  final int delayMs;
  final EntranceKind kind;
  final Widget child;

  static const _duration = Duration(milliseconds: 250);
  static const _settle = Cubic(0.2, 0.9, 0.3, 1.1);

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    final appear = child
        .animate(delay: Duration(milliseconds: delayMs))
        .fadeIn(duration: _duration, curve: Curves.easeOut);
    return switch (kind) {
      EntranceKind.rise => appear.moveY(begin: 12, end: 0, duration: _duration),
      EntranceKind.pop => appear.scaleXY(
        begin: 0.85,
        end: 1,
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeOutBack,
      ),
      EntranceKind.drop => appear.moveY(
        begin: -48,
        end: 0,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeOutBack,
      ),
      EntranceKind.growUp => appear.scaleY(
        begin: 0,
        end: 1,
        alignment: Alignment.bottomCenter,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeOutBack,
      ),
      EntranceKind.growRight => appear.scaleX(
        begin: 0,
        end: 1,
        alignment: Alignment.centerLeft,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeOutCubic,
      ),
      EntranceKind.fromLeft || EntranceKind.fromRight => appear.moveX(
        begin: kind == EntranceKind.fromLeft ? -140 : 140,
        end: 0,
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeOutBack,
      ),
      EntranceKind.spin =>
        appear
            .rotate(
              begin: -0.5,
              end: 0,
              duration: const Duration(milliseconds: 700),
              curve: _settle,
            )
            .scaleXY(
              begin: 0.6,
              end: 1,
              duration: const Duration(milliseconds: 700),
              curve: _settle,
            ),
    };
  }
}
