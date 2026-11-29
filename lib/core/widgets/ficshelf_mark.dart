import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

class FicshelfMark extends StatelessWidget {
  const new({required this.color, this.size = 64, super.key});
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: _FicshelfMarkPainter(color));
}

const _viewport = Rect.fromLTWH(28, 26, 52, 52);
const _bookRadius = Radius.circular(2.5); // design-ok: logo glyph geometry
const _leaningBookPivot = Offset(70, 69);
const double _leaningBookAngle = 14 * math.pi / 180;

class _FicshelfMarkPainter extends CustomPainter {
  const new(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    canvas
      ..scale(size.width / _viewport.width, size.height / _viewport.height)
      ..translate(-_viewport.left, -_viewport.top)
      ..drawRRect(RRect.fromLTRBR(30, 72, 76, 77, _bookRadius), paint)
      ..drawPath(_book(31, 35, 41), paint)
      ..drawPath(_book(45, 27, 33), paint)
      ..translate(_leaningBookPivot.dx, _leaningBookPivot.dy)
      ..rotate(_leaningBookAngle)
      ..translate(-_leaningBookPivot.dx, -_leaningBookPivot.dy)
      ..drawPath(_book(59, 33, 39), paint);
  }

  Path _book(double left, double top, double band) => Path()
    ..fillType = PathFillType.evenOdd
    ..addRRect(RRect.fromLTRBR(left, top, left + 11, 69, _bookRadius))
    ..addRect(Rect.fromLTWH(left + 2.5, band, 6, 2.2));

  @override
  bool shouldRepaint(_FicshelfMarkPainter oldDelegate) => oldDelegate.color != color;
}
