import 'dart:math' as math;

import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/widgets/domain/fic_cover.dart';
import 'package:ficshelf/features/wrapped/wrapped_slide.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_ui/material_ui.dart';

const double _coverWidth = 96;
const double _coverGap = 12;
const _coversPerRow = 12;

class IntroSlide extends WrappedSlide {
  const new({required this.year, required this.fics, super.key});

  final int year;
  final List<Fic> fics;

  @override
  WrappedPalette get palette => WrappedPalette.navyFoil;

  @override
  Widget build(BuildContext context) {
    final rowA = [for (var i = 0; i < fics.length; i += 2) fics[i]];
    final rowB = fics.length < 2 ? rowA : [for (var i = 1; i < fics.length; i += 2) fics[i]];

    return Column(
      crossAxisAlignment: .stretch,
      children: [
        ExcludeSemantics(
          child: Transform.rotate(
            angle: -6 * math.pi / 180,
            child: Column(
              spacing: _coverGap,
              children: [
                _CoverMarquee(fics: rowA.take(_coversPerRow).toList(), period: 40),
                _CoverMarquee(fics: rowB.take(_coversPerRow).toList(), period: 52, reverse: true),
              ],
            ),
          ),
        ),
        const Spacer(),
        Padding(
          padding: WrappedSlide.horizontalPadding,
          child: Column(
            crossAxisAlignment: .start,
            spacing: WrappedSpace.sm,
            children: [
              Entrance(
                100,
                child: Text(
                  'Your year on the shelf',
                  style: WrappedText.label.copyWith(color: palette.accent),
                ),
              ),
              Entrance(
                200,
                kind: .pop,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text('$year', style: WrappedText.number(132)),
                ),
              ),
              Entrance(
                450,
                child: Text.rich(
                  TextSpan(
                    text: 'Every fic you finished this year, ',
                    children: [emphasised('counted, timed and ranked.')],
                  ),
                  style: WrappedText.headline(26).copyWith(height: 1.18),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _CoverMarquee extends HookWidget {
  const new({required this.fics, required this.period, this.reverse = false});

  final List<Fic> fics;
  final int period;
  final bool reverse;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final controller = useAnimationController(duration: Duration(seconds: period));
    useEffect(() {
      reduceMotion ? controller.stop() : controller.repeat();
      return null;
    }, [reduceMotion]);

    if (fics.isEmpty) return const SizedBox.shrink();
    final loopWidth = fics.length * (_coverWidth + _coverGap);
    final copies = (MediaQuery.sizeOf(context).width * 1.2 / loopWidth).ceil() + 1;

    return SizedBox(
      height: FicCover.heightFor(_coverWidth),
      child: OverflowBox(
        alignment: Alignment.centerLeft,
        maxWidth: double.infinity,
        child: AnimatedBuilder(
          animation: controller,
          builder: (context, row) {
            final t = reverse ? 1 - controller.value : controller.value;
            return Transform.translate(offset: Offset(-t * loopWidth - 40, 0), child: row);
          },
          child: Row(
            mainAxisSize: .min,
            spacing: _coverGap,
            children: [
              for (var i = 0; i < copies; i++)
                for (final fic in fics) FicCover(fic: fic, width: _coverWidth),
            ],
          ),
        ),
      ),
    );
  }
}
