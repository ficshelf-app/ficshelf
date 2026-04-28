import 'dart:math' as math;

import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:flutter/material.dart';
import 'package:widgetbook_annotation/widgetbook_annotation.dart' as widgetbook;

class BookTurningLoader extends StatefulWidget {
  final double width;
  final double height;
  final Color? color;
  final Color? shadowColor;
  final Duration duration;
  final double borderRadius;

  const BookTurningLoader({
    super.key,
    this.width = 60,
    this.height = 40,
    this.color,
    this.shadowColor,
    this.duration = const Duration(milliseconds: 1500),
    this.borderRadius = 6.0,
  });

  @override
  State<BookTurningLoader> createState() => _BookTurningLoaderState();
}

class _BookTurningLoaderState extends State<BookTurningLoader> with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration)..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final defaultPageColor = context.primaryContainer;
    final defaultShadowColor = theme.shadowColor.alphaPercent(8);
    final lineColor = theme.colorScheme.onSurface.alphaPercent(20);

    final baseColor = widget.color ?? defaultPageColor;
    final hsl = HSLColor.fromColor(baseColor);
    final turningPageColor = hsl.withLightness((hsl.lightness + 0.05).clamp(0.0, 1.0)).toColor();

    return SizedBox(
      width: widget.width,
      height: widget.height,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          final curvedProgress = Curves.easeInOut.transform(_controller.value);

          return CustomPaint(
            painter: _BookLoaderPainter(
              progress: curvedProgress,
              color: baseColor,
              turningPageColor: turningPageColor,
              shadowColor: widget.shadowColor ?? defaultShadowColor,
              lineColor: lineColor,
              borderRadius: widget.borderRadius,
            ),
          );
        },
      ),
    );
  }
}

class _BookLoaderPainter extends CustomPainter {
  final double progress;
  final Color color;
  final Color turningPageColor;
  final Color shadowColor;
  final Color lineColor;
  final double borderRadius;

  _BookLoaderPainter({
    required this.progress,
    required this.color,
    required this.turningPageColor,
    required this.shadowColor,
    required this.lineColor,
    required this.borderRadius,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final double halfWidth = size.width / 2;
    final double pageHeight = size.height;
    final Paint paint = Paint()..color = color;
    final Paint shadowPaint = Paint()..color = shadowColor;
    final Paint linePaint = Paint()
      ..color = lineColor
      ..strokeWidth = 1.0
      ..strokeCap = .round;

    final Radius radius = .circular(borderRadius);
    final leftRect = Rect.fromLTWH(0, 0, halfWidth, pageHeight);
    final leftRRect = RRect.fromRectAndCorners(leftRect, topLeft: radius, bottomLeft: radius);
    canvas.drawRRect(leftRRect, paint);
    _drawLines(canvas, leftRect, linePaint, isRightSide: false);

    final rightRect = Rect.fromLTWH(halfWidth, 0, halfWidth, pageHeight);
    final rightRRect = RRect.fromRectAndCorners(rightRect, topRight: radius, bottomRight: radius);
    canvas.drawRRect(rightRRect, paint);
    _drawLines(canvas, rightRect, linePaint, isRightSide: true);

    final Paint spinePaint = Paint()
      ..color = Colors.black12
      ..strokeWidth = 0.5;
    canvas.drawLine(Offset(halfWidth, 0), Offset(halfWidth, pageHeight), spinePaint);

    _drawShadow(canvas, size, halfWidth, pageHeight, shadowPaint, radius - const .circular(2));
    _drawTurningPage(canvas, size, halfWidth, pageHeight, turningPageColor, linePaint, radius);
  }

  void _drawLines(Canvas canvas, Rect rect, Paint paint, {required bool isRightSide}) {
    final double paddingX = rect.width * 0.15;
    final double paddingY = rect.height * 0.15;
    final double lineSpacing = rect.height * 0.12;
    final double contentWidth = rect.width - (paddingX * 2);

    if (contentWidth <= 2) return;

    double currentY = rect.top + paddingY;

    for (int i = 0; i < 5; i++) {
      canvas.drawLine(
        Offset(rect.left + paddingX, currentY),
        // Shorten the last line slightly on right-side pages for variety.
        Offset(rect.right - paddingX * (isRightSide && i == 4 ? 2 : 1), currentY),
        paint,
      );
      currentY += lineSpacing;
    }
  }

  void _drawShadow(
    Canvas canvas,
    Size size,
    double halfWidth,
    double pageHeight,
    Paint paint,
    Radius radius,
  ) {
    double currentWidth = 0;

    if (progress <= 0.5) {
      double t = progress * 2;
      double widthFactor = 1.0 - (t * t * t * t * t * t);

      currentWidth = halfWidth * widthFactor;

      final shadowRect = Rect.fromLTWH(halfWidth, 0, currentWidth, pageHeight);
      final shadowRRect = RRect.fromRectAndCorners(
        shadowRect,
        topRight: radius,
        bottomRight: radius,
      );

      canvas.drawRRect(shadowRRect, paint);
    } else {
      double t = (progress - 0.5) * 2;
      double widthFactor = math.pow(t, 0.25).toDouble();

      currentWidth = halfWidth * widthFactor;

      final shadowRect = Rect.fromLTWH(halfWidth - currentWidth, 0, currentWidth, pageHeight);
      final shadowRRect = RRect.fromRectAndCorners(shadowRect, topLeft: radius, bottomLeft: radius);

      canvas.drawRRect(shadowRRect, paint);
    }
  }

  void _drawTurningPage(
    Canvas canvas,
    Size size,
    double halfWidth,
    double pageHeight,
    Color highlightColor,
    Paint linePaint,
    Radius radius,
  ) {
    double currentWidth = 0;

    final double intensity = math.sin(progress * math.pi);
    final Color currentColor = Color.lerp(color, highlightColor, intensity)!;

    final Paint paint = Paint()..color = currentColor;

    if (progress <= 0.5) {
      double t = progress * 2;
      currentWidth = halfWidth * (1 - t);

      final rect = Rect.fromLTWH(halfWidth, 0, currentWidth, pageHeight);

      final rRect = RRect.fromRectAndCorners(rect, topRight: radius, bottomRight: radius);

      canvas.drawRRect(rRect, paint);
      _drawLines(canvas, rect, linePaint, isRightSide: true);
    } else {
      double t = (progress - 0.5) * 2;
      currentWidth = halfWidth * t;

      final rect = Rect.fromLTWH(halfWidth - currentWidth, 0, currentWidth, pageHeight);

      final rRect = RRect.fromRectAndCorners(rect, topLeft: radius, bottomLeft: radius);

      canvas.drawRRect(rRect, paint);
      _drawLines(canvas, rect, linePaint, isRightSide: false);
    }
  }

  @override
  bool shouldRepaint(covariant _BookLoaderPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.color != color ||
        oldDelegate.shadowColor != shadowColor ||
        oldDelegate.lineColor != lineColor ||
        oldDelegate.borderRadius != borderRadius;
  }
}

@widgetbook.UseCase(name: 'Default', type: BookTurningLoader)
Widget buildBookTurningLoaderUseCase(BuildContext context) {
  return const Center(child: BookTurningLoader());
}

