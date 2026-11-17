import 'dart:math' as math;

import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/app_haptics.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:flutter/physics.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart' hide RoundedPolygon;

class CelebrationOverlay extends HookWidget {
  const new({super.key, this.onDismiss});

  final VoidCallback? onDismiss;

  @override
  Widget build(BuildContext context) {
    final scheme = M3ETheme.of(context).colorScheme;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final controller = useAnimationController(
      duration: reduceMotion
          ? const Duration(milliseconds: 900)
          : const Duration(milliseconds: 2400),
    );
    final poppers = useMemoized(_spawnPoppers);

    useEffect(() {
      AppHaptics.celebrate();
      controller.forward().whenComplete(() => onDismiss?.call());
      return null;
    }, [controller]);

    return Semantics(
      liveRegion: true,
      label: 'Finished',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onDismiss,
        child: FadeTransition(
          opacity: Tween<double>(begin: 1, end: 0).animate(
            CurvedAnimation(
              parent: controller,
              curve: const Interval(0.88, 1, curve: Curves.easeIn),
            ),
          ),
          child: Stack(
            alignment: .center,
            children: [
              if (!reduceMotion)
                Positioned.fill(
                  child: CustomPaint(
                    painter: _PopperPainter(
                      animation: controller,
                      poppers: poppers,
                      colors: [
                        scheme.primary,
                        scheme.tertiary,
                        scheme.secondary,
                        scheme.primaryContainer,
                        scheme.tertiaryContainer,
                        scheme.secondaryContainer,
                      ],
                    ),
                  ),
                ),
              Column(
                mainAxisSize: .min,
                spacing: AppSpacing.xl,
                children: [
                  _Seal(animation: controller),
                  _FinishedLabel(animation: controller),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Seal extends StatelessWidget {
  const new({required this.animation});

  final Animation<double> animation;

  @override
  Widget build(BuildContext context) {
    final scheme = M3ETheme.of(context).colorScheme;
    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) => Transform.rotate(
        angle: math.sin(animation.value * 50) * 0.12 * math.exp(-animation.value * 6),
        child: child,
      ),
      child: ScaleTransition(
        scale: CurvedAnimation(
          parent: animation,
          curve: Interval(0, 0.3, curve: _bounce),
        ),
        child: M3EShapeContainer.cookie9Sided(
          width: 120,
          height: 120,
          color: scheme.primary,
          child: Center(
            child: Icon(
              M3EIcons.check_rounded,
              size: 60, // design-ok: half the 120dp celebration seal
              color: scheme.onPrimary,
            ),
          ),
        ),
      ),
    );
  }
}

class _FinishedLabel extends StatelessWidget {
  const new({required this.animation});

  final Animation<double> animation;

  @override
  Widget build(BuildContext context) {
    final scheme = M3ETheme.of(context).colorScheme;
    final curved = CurvedAnimation(
      parent: animation,
      curve: const Interval(0.3, 0.55, curve: Curves.easeOutCubic),
    );
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween(begin: const Offset(0, 0.4), end: Offset.zero).animate(curved),
        child: DecoratedBox(
          decoration: ShapeDecoration(
            color: scheme.secondaryContainer,
            shape: const StadiumBorder(),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl, vertical: AppSpacing.md),
            child: Text(
              'Finished!',
              style: context.textTheme.titleMedium?.copyWith(
                color: scheme.onSecondaryContainer,
                fontWeight: .w700,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SpringCurve extends Curve {
  new(M3ESpring spring) : _simulation = SpringSimulation(spring.toDescription(), 0, 1, 0);

  final SpringSimulation _simulation;

  @override
  double transformInternal(double t) => _simulation.x(t);
}

final Curve _bounce = _SpringCurve(M3EMotion.expressiveSpatialPress);

typedef _Popper = ({
  int side,
  int kind,
  Offset velocity,
  double size,
  double spin,
  double flip,
  int color,
  double delay,
  RoundedPolygon shape,
});

List<_Popper> _spawnPoppers() {
  final random = math.Random(5);
  final shapes = <RoundedPolygon>[
    M3EMaterialNewShapes.flower,
    M3EMaterialNewShapes.clover4Leaf,
    M3EMaterialNewShapes.heart,
    M3EMaterialNewShapes.sunny,
    M3EMaterialNewShapes.gem,
  ];
  final poppers = <_Popper>[];
  for (var wave = 0; wave < 2; wave++) {
    for (var side = 0; side < 2; side++) {
      for (var i = 0; i < 15; i++) {
        final degrees = side == 0
            ? -(30 + random.nextDouble() * 50)
            : -(100 + random.nextDouble() * 50);
        final speed = (wave == 0 ? 1.0 : 0.78) * (1060 + random.nextDouble() * 730);
        poppers.add((
          side: side,
          kind: random.nextInt(3),
          velocity: Offset.fromDirection(degrees * math.pi / 180, speed),
          size: 12 + random.nextDouble() * 14,
          spin: (random.nextDouble() - 0.5) * 10,
          flip: 4 + random.nextDouble() * 6,
          color: poppers.length,
          delay: wave * 0.3 + random.nextDouble() * 0.04,
          shape: shapes[random.nextInt(shapes.length)],
        ));
      }
    }
  }
  return poppers;
}

final _shapePaths = <RoundedPolygon, Path>{};

Path _unitPath(RoundedPolygon polygon) => _shapePaths.putIfAbsent(polygon, () {
  final path = polygon.toPath();
  final bounds = path.getBounds();
  final scale = 1 / math.max(bounds.width, bounds.height);
  final matrix = Matrix4.identity()
    ..scaleByDouble(scale, scale, 1, 1)
    ..translateByDouble(-bounds.center.dx, -bounds.center.dy, 0, 1);
  return path.transform(matrix.storage);
});

class _PopperPainter extends CustomPainter {
  new({required this.animation, required this.poppers, required this.colors})
    : super(repaint: animation);

  final Animation<double> animation;
  final List<_Popper> poppers;
  final List<Color> colors;

  static const _drag = 1.4;
  static const _gravity = 900.0;
  static const _flightSeconds = 1.9;

  Offset _muzzle(int side, Size size) => Offset(side == 0 ? 12 : size.width - 12, size.height - 12);

  @override
  void paint(Canvas canvas, Size size) {
    final t = animation.value;
    _paintMuzzleFlashes(canvas, size, t);

    for (final popper in poppers) {
      final local = ((t - popper.delay) / 0.7).clamp(0.0, 1.0);
      if (local == 0 || local == 1) continue;
      final s = local * _flightSeconds;
      final decay = (1 - math.exp(-_drag * s)) / _drag;
      final position =
          _muzzle(popper.side, size) +
          Offset(
            popper.velocity.dx * decay,
            popper.velocity.dy * decay + _gravity / _drag * (s - decay),
          );
      final fade = 1 - Curves.easeIn.transform(((local - 0.6) / 0.4).clamp(0.0, 1.0));
      final paint = Paint()..color = colors[popper.color % colors.length].alphaPercent(fade * 100);

      switch (popper.kind) {
        case 0:
          canvas
            ..save()
            ..translate(position.dx, position.dy)
            ..rotate(popper.spin * s)
            ..scale(popper.size * 1.3)
            ..drawPath(_unitPath(popper.shape), paint)
            ..restore();
        case 1:
          canvas
            ..save()
            ..translate(position.dx, position.dy)
            ..rotate(popper.spin * s)
            ..scale(1, math.max(0.2, math.cos(s * popper.flip).abs()))
            ..drawRRect(
              RRect.fromRectAndRadius(
                Rect.fromCenter(center: Offset.zero, width: 5, height: popper.size * 1.8),
                const Radius.circular(2.5), // design-ok: half the 5dp streamer width
              ),
              paint,
            )
            ..restore();
        default:
          canvas.drawCircle(position, popper.size * 0.3, paint);
      }
    }
  }

  void _paintMuzzleFlashes(Canvas canvas, Size size, double t) {
    for (var wave = 0; wave < 2; wave++) {
      final local = (t - wave * 0.3) / 0.12;
      if (local <= 0 || local >= 1) continue;
      for (var side = 0; side < 2; side++) {
        final muzzle = _muzzle(side, size);
        final reach = 90 * Curves.easeOutCubic.transform(local);
        final paint = Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = 8 * (1 - local) + 1
          ..color = colors[side].alphaPercent((1 - local) * 70);
        canvas.drawCircle(muzzle, reach, paint);
        for (var k = 0; k < 8; k++) {
          final direction = Offset.fromDirection(-k * math.pi / 8);
          canvas.drawLine(
            muzzle + direction * (reach * 0.5),
            muzzle + direction * (reach * 1.15),
            paint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(_PopperPainter oldDelegate) => oldDelegate.colors != colors;
}

Future<void> showCelebrationOverlay(BuildContext context) {
  return showDialog<void>(
    context: context,
    barrierColor: M3ETheme.of(context).colorScheme.scrim.alphaPercent(32),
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
