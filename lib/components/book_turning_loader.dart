import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:flutter/material.dart';
import 'dart:math' as math;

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
    // Use surface container or surface for better contrast depending on theme
    final defaultPageColor = context.primaryContainer;
    // Increased opacity to 0.6
    final defaultShadowColor = theme.shadowColor.withValues(alpha: 0.08);
    final lineColor = theme.colorScheme.onSurface.withValues(alpha: 0.2);

    // Turning page color: slightly lighter than the base color
    final baseColor = widget.color ?? defaultPageColor;
    final hsl = HSLColor.fromColor(baseColor);
    final turningPageColor = hsl.withLightness((hsl.lightness + 0.05).clamp(0.0, 1.0)).toColor();

    return SizedBox(
      width: widget.width,
      height: widget.height,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          // Add a curve to make the turning feel more natural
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

    // Static Left Page (Read stack)
    // Rounded corners on TopLeft and BottomLeft
    final leftRect = Rect.fromLTWH(0, 0, halfWidth, pageHeight);
    final leftRRect = RRect.fromRectAndCorners(leftRect, topLeft: radius, bottomLeft: radius);
    canvas.drawRRect(leftRRect, paint);
    _drawLines(canvas, leftRect, linePaint, isRightSide: false);

    // Static Right Page (Unread stack)
    // Rounded corners on TopRight and BottomRight
    final rightRect = Rect.fromLTWH(halfWidth, 0, halfWidth, pageHeight);
    final rightRRect = RRect.fromRectAndCorners(rightRect, topRight: radius, bottomRight: radius);
    canvas.drawRRect(rightRRect, paint);
    _drawLines(canvas, rightRect, linePaint, isRightSide: true);

    // Separator line (spine) - optional, but helps definition
    final Paint spinePaint = Paint()
      ..color = Colors.black12
      ..strokeWidth = 0.5;
    canvas.drawLine(Offset(halfWidth, 0), Offset(halfWidth, pageHeight), spinePaint);

    // Draw Shadow for turning page
    _drawShadow(canvas, size, halfWidth, pageHeight, shadowPaint, radius - const .circular(2));

    // Draw Turning Page
    _drawTurningPage(canvas, size, halfWidth, pageHeight, turningPageColor, linePaint, radius);
  }

  void _drawLines(Canvas canvas, Rect rect, Paint paint, {required bool isRightSide}) {
    // Draw some "text" lines
    final double paddingX = rect.width * 0.15;
    final double paddingY = rect.height * 0.15;
    final double lineSpacing = rect.height * 0.12;
    final double contentWidth = rect.width - (paddingX * 2);

    if (contentWidth <= 2) return; // Don't draw if too narrow

    double currentY = rect.top + paddingY;

    // Draw 4-5 lines
    for (int i = 0; i < 5; i++) {
      // Just uniform lines for now, maybe vary length slightly?
      // Let's keep it simple.

      // Right side pages: Lines start from Left (spine) + padding
      // Left side pages: Lines start from Left (edge) + padding

      // Actually, rect.left handles the offset.
      // For right side: rect.left is halfWidth. paddingX adds to it.
      // For left side: rect.left is 0. paddingX adds to it.
      // Logic works for both static pages.

      // However, for the *Turning* page, we need to be careful about where we draw relative to the "spine".
      // If width is shrinking, lines should shrink.

      canvas.drawLine(
        Offset(rect.left + paddingX, currentY),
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

    // Logic from previous step maintained
    if (progress <= 0.5) {
      // Right to Middle (shrinking)
      // Page goes from halfWidth to 0
      // Shadow lags (stays wide longer)

      double t = progress * 2;
      // Exaggerated lag: cubic curve makes it stay close to 1.0 for longer
      double widthFactor = 1.0 - (t * t * t * t * t * t); // Power of 4 for strong lag

      currentWidth = halfWidth * widthFactor;

      // Shadow under turning page (Right side)
      final shadowRect = Rect.fromLTWH(halfWidth, 0, currentWidth, pageHeight);
      // Shadow should probably have same rounding as the page it shadows?
      // Yes, Right rounding.
      final shadowRRect = RRect.fromRectAndCorners(
        shadowRect,
        topRight: radius,
        bottomRight: radius,
      );

      canvas.drawRRect(shadowRRect, paint);
    } else {
      // Middle to Left (growing)
      // Shadow leads (grows faster)

      double t = (progress - 0.5) * 2;
      // Exaggerated lead: root curve makes it shoot up to 1.0 quickly
      double widthFactor = math.pow(t, 0.25).toDouble();

      currentWidth = halfWidth * widthFactor;

      // Shadow under turning page (Left side)
      // Growing from spine (right) to left.
      // Rect left = halfWidth - currentWidth

      final shadowRect = Rect.fromLTWH(halfWidth - currentWidth, 0, currentWidth, pageHeight);
      // Left rounding
      final shadowRRect = RRect.fromRectAndCorners(shadowRect, topLeft: radius, bottomLeft: radius);

      canvas.drawRRect(shadowRRect, paint);
    }
  }

  void _drawTurningPage(
    Canvas canvas,
    Size size,
    double halfWidth,
    double pageHeight,
    Color highLightColor,
    Paint linePaint,
    Radius radius,
  ) {
    double currentWidth = 0;

    // Interpolate color: Start at base color, peak at highlight, end at base.
    // Use Sine wave for smooth transition: sin(0) = 0, sin(pi/2) = 1, sin(pi) = 0.
    // progress goes 0.0 -> 1.0.
    // We want peak around 0.5? Yes.
    // sin(progress * pi)

    final double intensity = math.sin(progress * math.pi);
    final Color currentColor = Color.lerp(color, highLightColor, intensity)!;

    final Paint paint = Paint()..color = currentColor;

    if (progress <= 0.5) {
      // Right to Middle
      // 0.0 -> 0.5 maps to Width: Max -> 0
      double t = progress * 2;
      currentWidth = halfWidth * (1 - t);

      final rect = Rect.fromLTWH(halfWidth, 0, currentWidth, pageHeight);

      // Rounded Right corners
      final rRect = RRect.fromRectAndCorners(rect, topRight: radius, bottomRight: radius);

      canvas.drawRRect(rRect, paint);

      // Draw lines on turning page
      // It's a right-side page.
      _drawLines(canvas, rect, linePaint, isRightSide: true);
    } else {
      // Middle to Left
      // 0.5 -> 1.0 maps to Width: 0 -> Max
      double t = (progress - 0.5) * 2;
      currentWidth = halfWidth * t;

      // Drawn on the left side, anchored at center (spine).
      // X = halfWidth - currentWidth
      final rect = Rect.fromLTWH(halfWidth - currentWidth, 0, currentWidth, pageHeight);

      // Rounded Left corners
      final rRect = RRect.fromRectAndCorners(rect, topLeft: radius, bottomLeft: radius);

      canvas.drawRRect(rRect, paint);

      // Draw lines on turning page
      // It's a left-side page.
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
