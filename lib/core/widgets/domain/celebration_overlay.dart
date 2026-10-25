import 'dart:async';
import 'dart:math' as math;

import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class CelebrationOverlay extends HookWidget {
  const new({super.key, this.onDismiss});

  final VoidCallback? onDismiss;

  @override
  Widget build(BuildContext context) {
    final controller = useAnimationController(duration: const Duration(milliseconds: 1200));
    final particles = useMemoized(_spawnParticles);

    useEffect(() {
      controller.forward();
      final timer = Timer(const Duration(milliseconds: 1200), () {
        onDismiss?.call();
      });
      return timer.cancel;
    }, [controller]);

    return Stack(
      alignment: Alignment.center,
      children: [
        CustomPaint(
          size: const Size.square(280),
          painter: _KudosBurstPainter(
            animation: controller,
            particles: particles,
            colors: [context.primary, context.secondary, context.tertiary],
          ),
        ),
        ScaleTransition(
          scale: CurvedAnimation(
            parent: controller,
            curve: const Interval(0, 0.35, curve: Curves.easeOutBack),
          ),
          child: Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(color: context.primary, shape: .circle),
            child: Icon(
              M3EIcons.check_rounded,
              size: 48,
              color: context.colorScheme.onPrimary,
            ), // design-ok: celebration badge
          ),
        ),
      ],
    );
  }
}

enum _KudosShape { heart, star, sparkle }

class _KudosParticle {
  const new({
    required this.angle,
    required this.distance,
    required this.size,
    required this.spin,
    required this.shape,
  });

  final double angle;
  final double distance;
  final double size;
  final double spin;
  final _KudosShape shape;
}

List<_KudosParticle> _spawnParticles() {
  final random = math.Random();
  const count = 28;
  return List.generate(count, (i) {
    return _KudosParticle(
      angle: i * 2 * math.pi / count + random.nextDouble() * 0.5,
      distance: 60 + random.nextDouble() * 50,
      size: 6 + random.nextDouble() * 6,
      spin: (random.nextDouble() - 0.5) * 2.5 * math.pi,
      shape: _KudosShape.values[random.nextInt(_KudosShape.values.length)],
    );
  });
}

class _KudosBurstPainter extends CustomPainter {
  new({required this.animation, required this.particles, required this.colors})
    : super(repaint: animation);

  final Animation<double> animation;
  final List<_KudosParticle> particles;
  final List<Color> colors;

  static final _unitShapes = <_KudosShape, Path>{
    _KudosShape.heart: _heartPath(),
    _KudosShape.star: _starPath(),
    _KudosShape.sparkle: _sparklePath(),
  };

  @override
  void paint(Canvas canvas, Size size) {
    final t = animation.value;
    if (t == 0) return;

    final center = size.center(Offset.zero);
    final travel = Curves.easeOutCubic.transform(t);
    final grow = Curves.easeOutBack.transform(math.min(1, t * 2.5));
    final fade = 1 - Curves.easeIn.transform(math.min(1, math.max(0, (t - 0.6) / 0.4)));

    for (final (i, particle) in particles.indexed) {
      final paint = Paint()..color = colors[i % colors.length].alphaPercent(fade * 100);
      final offset =
          Offset.fromDirection(particle.angle, particle.distance * travel) + Offset(0, 18 * t * t);
      canvas
        ..save()
        ..translate(center.dx + offset.dx, center.dy + offset.dy)
        ..rotate(particle.spin * t)
        ..scale(particle.size * grow)
        ..drawPath(_unitShapes[particle.shape]!, paint)
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_KudosBurstPainter oldDelegate) =>
      oldDelegate.colors != colors || oldDelegate.particles != particles;

  static Path _heartPath() {
    return Path()
      ..moveTo(0, 0.9)
      ..cubicTo(-1.4, -0.1, -0.6, -1.1, 0, -0.35)
      ..cubicTo(0.6, -1.1, 1.4, -0.1, 0, 0.9)
      ..close();
  }

  static Path _starPath() {
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final radius = i.isEven ? 1.0 : 0.45;
      final point = Offset.fromDirection(-math.pi / 2 + i * math.pi / 5, radius);
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    return path..close();
  }

  static Path _sparklePath() {
    const waist = 0.16;
    return Path()
      ..moveTo(0, -1)
      ..quadraticBezierTo(waist, -waist, 1, 0)
      ..quadraticBezierTo(waist, waist, 0, 1)
      ..quadraticBezierTo(-waist, waist, -1, 0)
      ..quadraticBezierTo(-waist, -waist, 0, -1)
      ..close();
  }
}

Future<void> showCelebrationOverlay(BuildContext context) {
  return showDialog<void>(
    context: context,
    barrierColor: M3ETheme.of(context).colorScheme.scrim.alphaPercent(32),
    barrierDismissible: false,
    builder: (dialogContext) => CelebrationOverlay(
      onDismiss: () {
        final route = ModalRoute.of(dialogContext);
        if (dialogContext.mounted && route?.isCurrent == true) {
          Navigator.of(dialogContext).pop();
        }
      },
    ),
  );
}
