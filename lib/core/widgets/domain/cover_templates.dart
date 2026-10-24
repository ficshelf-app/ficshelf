import 'dart:math' as math;
import 'dart:ui' as ui show Picture;

import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/widgets/domain/cover_engine.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

/// Virtual cover canvas every template paints into. Real widgets scale-blit
/// this onto their actual size.
const double coverCanvasWidth = 300;
const double coverCanvasHeight = 450;

/// Picks and paints one of the six Fine Press cover templates for
/// [title]/[author]. The template index (and every template-internal
/// variation) is derived deterministically from [rand], which is seeded from
/// the fic identity.
///
/// The v4 "Fine Press Series" unifies all six designs into one cohesive
/// family of foil-stamped bookbinding styles sharing a single typography
/// scheme (Cinzel 700/500) and a shared bookcloth/foil palette system.
void drawCoverTemplate(Canvas canvas, CoverRandom rand, String title, String author, bool isDark) {
  switch (rand.nextInt(6)) {
    case 0:
      LinenClothCover.draw(canvas, rand, title, author, isDark);
    case 1:
      QuarterBoundCover.draw(canvas, rand, title, author, isDark);
    case 2:
      CornerFiligreeCover.draw(canvas, rand, title, author, isDark);
    case 3:
      FinePressMedallionCover.draw(canvas, rand, title, author, isDark);
    case 4:
      DebossedHeritageCover.draw(canvas, rand, title, author, isDark);
    case 5:
      CelestialStarlineCover.draw(canvas, rand, title, author, isDark);
  }
}

typedef _BookPalette = ({Color cloth, Color texture, Color foil, Color labelBg});

const _bookPalettesDark = <_BookPalette>[
  (
    cloth: Color(0xFF4A1F28),
    texture: Color(0xFF331218),
    foil: Color(0xFFE8C872),
    labelBg: Color(0xFFFAF4EB),
  ),
  (
    cloth: Color(0xFF1F3D2F),
    texture: Color(0xFF152A20),
    foil: Color(0xFFE8C872),
    labelBg: Color(0xFFF4EFE6),
  ),
  (
    cloth: Color(0xFF1C2E4A),
    texture: Color(0xFF121E33),
    foil: Color(0xFFDCE2EE),
    labelBg: Color(0xFFF4F0E8),
  ),
  (
    cloth: Color(0xFF40291B),
    texture: Color(0xFF2A1A0F),
    foil: Color(0xFFE0B36B),
    labelBg: Color(0xFFF7F1E7),
  ),
  (
    cloth: Color(0xFF3F2340),
    texture: Color(0xFF291428),
    foil: Color(0xFFE8B9A0),
    labelBg: Color(0xFFF7F0F5),
  ),
  (
    cloth: Color(0xFF1B1B1C),
    texture: Color(0xFF0E0E0F),
    foil: Color(0xFFE8A572),
    labelBg: Color(0xFFF5EFEB),
  ),
  (
    cloth: Color(0xFF243844),
    texture: Color(0xFF17262E),
    foil: Color(0xFFE0CA82),
    labelBg: Color(0xFFF0F4F5),
  ),
  (
    cloth: Color(0xFF4B1A2E),
    texture: Color(0xFF30101D),
    foil: Color(0xFFF0DCA8),
    labelBg: Color(0xFFFBF2F0),
  ),
  (
    cloth: Color(0xFF18393C),
    texture: Color(0xFF0F2325),
    foil: Color(0xFFEDE6CF),
    labelBg: Color(0xFFF2F5F0),
  ),
];

const _bookPalettesLight = <_BookPalette>[
  (
    cloth: Color(0xFF6E2A37),
    texture: Color(0xFF541C27),
    foil: Color(0xFFF4D486),
    labelBg: Color(0xFFFDFBF7),
  ),
  (
    cloth: Color(0xFF2A5040),
    texture: Color(0xFF1C3A2E),
    foil: Color(0xFFF4D486),
    labelBg: Color(0xFFFDFBF7),
  ),
  (
    cloth: Color(0xFF2C4063),
    texture: Color(0xFF1D2E4A),
    foil: Color(0xFFF2EFE6),
    labelBg: Color(0xFFFAF8F3),
  ),
  (
    cloth: Color(0xFF4C3425),
    texture: Color(0xFF352115),
    foil: Color(0xFFF4D486),
    labelBg: Color(0xFFFDFBF7),
  ),
  (
    cloth: Color(0xFF4D294B),
    texture: Color(0xFF381B36),
    foil: Color(0xFFF4D486),
    labelBg: Color(0xFFFDFBF7),
  ),
  (
    cloth: Color(0xFF35393C),
    texture: Color(0xFF222527),
    foil: Color(0xFFE89F70),
    labelBg: Color(0xFFFAF6F4),
  ),
  (
    cloth: Color(0xFFF2EADB),
    texture: Color(0xFFE2D7C2),
    foil: Color(0xFF59261E),
    labelBg: Color(0xFFFFFFFF),
  ),
  (
    cloth: Color(0xFF8C4A2F),
    texture: Color(0xFF6E3419),
    foil: Color(0xFFF6DFA6),
    labelBg: Color(0xFFFDF8F2),
  ),
  (
    cloth: Color(0xFF27364F),
    texture: Color(0xFF182338),
    foil: Color(0xFFE9E2CE),
    labelBg: Color(0xFFF8F8F4),
  ),
];

/// Shared vector texture painters — one physical binding material per
/// template, drawn in canvas space with zero asset overhead. These run once
/// per cover (on cache miss) inside the recorded [ui.Picture].
abstract final class CoverTextures {
  static final Path _linenWeavePath = () {
    final path = Path();
    for (double x = -450; x < coverCanvasWidth + 450; x += 20) {
      path
        ..moveTo(x, 0)
        ..lineTo(x + 450, coverCanvasHeight)
        ..moveTo(x + 450, 0)
        ..lineTo(x, coverCanvasHeight);
    }
    return path;
  }();

  static final Path _moroccoLeatherPath = () {
    final path = Path();
    for (double y = 0; y < coverCanvasHeight; y += 13) {
      final rowIndex = (y / 13).floor();
      final xShift = rowIndex.isEven ? 0.0 : 6.5;
      for (double x = -10; x < coverCanvasWidth + 10; x += 13) {
        final cx = x + xShift;
        path
          ..addOval(Rect.fromCircle(center: Offset(cx + 2.5, y + 2.5), radius: 1.3))
          ..addOval(Rect.fromCircle(center: Offset(cx + 9.0, y + 3.5), radius: 1.1))
          ..addOval(Rect.fromCircle(center: Offset(cx + 6.0, y + 7.5), radius: 1.4))
          ..addOval(Rect.fromCircle(center: Offset(cx + 1.5, y + 10.5), radius: 1))
          ..addOval(Rect.fromCircle(center: Offset(cx + 10.5, y + 10.0), radius: 1.3));
      }
    }
    return path;
  }();

  static final Path _laidRibPath = () {
    final path = Path();
    for (double y = 0; y < coverCanvasHeight; y += 6) {
      path
        ..moveTo(0, y)
        ..lineTo(coverCanvasWidth, y);
    }
    return path;
  }();

  static final Path _laidChainPath = () {
    final path = Path();
    for (double x = 0; x < coverCanvasWidth; x += 28) {
      path
        ..moveTo(x, 0)
        ..lineTo(x, coverCanvasHeight);
    }
    return path;
  }();

  static final Path _diamondBuckramPath = () {
    final path = Path();
    for (double y = 0; y < coverCanvasHeight; y += 12) {
      for (double x = 0; x < coverCanvasWidth; x += 12) {
        path
          ..moveTo(x + 6, y)
          ..lineTo(x + 12, y + 6)
          ..lineTo(x + 6, y + 12)
          ..lineTo(x, y + 6)
          ..close();
      }
    }
    return path;
  }();

  static final Path _herringboneTwillPath = () {
    final path = Path();
    for (double y = 0; y < coverCanvasHeight; y += 12) {
      for (double x = 0; x < coverCanvasWidth; x += 12) {
        path
          ..moveTo(x, y)
          ..lineTo(x + 6, y + 6)
          ..lineTo(x + 12, y)
          ..moveTo(x, y + 12)
          ..lineTo(x + 6, y + 6)
          ..lineTo(x + 12, y + 12);
      }
    }
    return path;
  }();

  static final Path _moireSilkPath = () {
    final path = Path();
    for (double y = 0; y < coverCanvasHeight; y += 18) {
      final row = (y / 18).floor();
      final phase = (row % 4) * 6.0;
      final amp = row.isEven ? 5.5 : 3.5;
      for (double x = -24; x < coverCanvasWidth + 24; x += 24) {
        final px = x + phase;
        path
          ..moveTo(px, y + 4)
          ..quadraticBezierTo(px + 12, y + 4 - amp, px + 24, y + 4)
          ..moveTo(px, y + 13)
          ..quadraticBezierTo(px + 12, y + 13 + amp, px + 24, y + 13);
      }
    }
    return path;
  }();

  /// 1. Linen Crossweave (Linen Cloth Hardcover).
  static void drawLinenWeave(Canvas canvas, Color color) {
    final paint = Paint()
      ..color = color.alphaPercent(42)
      ..strokeWidth = 0.8
      ..style = .stroke;
    canvas.drawPath(_linenWeavePath, paint);
  }

  /// 2. Morocco Pebble Leather (Quarter-Bound Leather).
  static void drawMoroccoLeather(Canvas canvas, Color color) {
    final paint = Paint()
      ..color = color.alphaPercent(36)
      ..style = .fill;
    canvas.drawPath(_moroccoLeatherPath, paint);
  }

  /// 3. Laid Antique Rib (Gilded Corner Filigree).
  static void drawLaidRib(Canvas canvas, Color color) {
    final ribPaint = Paint()
      ..color = color.alphaPercent(28)
      ..strokeWidth = 0.8;
    final chainPaint = Paint()
      ..color = color.alphaPercent(18)
      ..strokeWidth = 0.5;
    canvas
      ..drawPath(_laidRibPath, ribPaint)
      ..drawPath(_laidChainPath, chainPaint);
  }

  /// 4. Diamond Buckram (Fine Press Medallion).
  static void drawDiamondBuckram(Canvas canvas, Color color) {
    final paint = Paint()
      ..color = color.alphaPercent(38)
      ..strokeWidth = 0.85
      ..style = .stroke;
    canvas.drawPath(_diamondBuckramPath, paint);
  }

  /// 5. Herringbone Canvas Twill (Debossed Heritage Panel).
  static void drawHerringboneTwill(Canvas canvas, Color color) {
    final paint = Paint()
      ..color = color.alphaPercent(34)
      ..strokeWidth = 0.95
      ..style = .stroke;
    canvas.drawPath(_herringboneTwillPath, paint);
  }

  /// 6. Moiré Silk Watermark (Celestial Starline).
  static void drawMoireSilk(Canvas canvas, Color color) {
    final paint = Paint()
      ..color = color.alphaPercent(28)
      ..strokeWidth = 0.95
      ..style = .stroke;
    canvas.drawPath(_moireSilkPath, paint);
  }
}

void _fillBackground(Canvas canvas, Color color) {
  canvas.drawRect(
    const .fromLTWH(0, 0, coverCanvasWidth, coverCanvasHeight),
    Paint()..color = color,
  );
}

@visibleForTesting
String coverFontFamily = 'Cinzel';

@visibleForTesting
FontWeight coverTitleWeight = .w700;

@visibleForTesting
FontWeight coverAuthorWeight = .w500;

TextStyle _cinzel({double? fontSize, double? letterSpacing, FontWeight? fontWeight}) => TextStyle(
  fontFamily: coverFontFamily,
  fontWeight: fontWeight ?? .w400,
  fontSize: fontSize,
  letterSpacing: letterSpacing,
);

String _initial(String text) =>
    text.trim().isNotEmpty ? text.trim().substring(0, 1).toUpperCase() : '?';

Paint _stroke(Color color, double strokeWidth, {double opacityPercent = 100}) => Paint()
  ..color = color.alphaPercent(opacityPercent)
  ..style = .stroke
  ..strokeWidth = strokeWidth;

/// Draws a classical French swelled rule (tapering to hairline points with a
/// center diamond accent).
void _drawRule(
  Canvas canvas,
  double centerX,
  double y,
  double width,
  double height,
  Color foil, {
  double opacityPercent = 75,
  bool withDiamond = true,
}) {
  final halfW = width / 2;
  final halfH = height / 2;
  final path = Path()
    ..moveTo(centerX - halfW, y)
    ..quadraticBezierTo(centerX - halfW * 0.45, y - halfH, centerX, y - halfH * 1.25)
    ..quadraticBezierTo(centerX + halfW * 0.45, y - halfH, centerX + halfW, y)
    ..quadraticBezierTo(centerX + halfW * 0.45, y + halfH, centerX, y + halfH * 1.25)
    ..quadraticBezierTo(centerX - halfW * 0.45, y + halfH, centerX - halfW, y)
    ..close();

  final fill = Paint()
    ..color = foil.alphaPercent(opacityPercent)
    ..style = .fill;
  canvas.drawPath(path, fill);

  if (withDiamond) {
    final dSize = height * 2.0;
    final dPath = Path()
      ..moveTo(centerX, y - dSize)
      ..lineTo(centerX + dSize * 0.75, y)
      ..lineTo(centerX, y + dSize)
      ..lineTo(centerX - dSize * 0.75, y)
      ..close();
    canvas.drawPath(dPath, fill);
  }
}

/// Draws a dashed straight line (dart:ui exposes no dash path effect).
void _drawDashedLine(
  Canvas canvas,
  Offset from,
  Offset to,
  Paint paint, {
  double dash = 3,
  double gap = 4,
}) {
  final delta = to - from;
  final length = delta.distance;
  if (length == 0) return;
  final dir = Offset(delta.dx / length, delta.dy / length);
  var distance = 0.0;
  while (distance < length) {
    final end = math.min(distance + dash, length);
    canvas.drawLine(from + dir * distance, from + dir * end, paint);
    distance = end + gap;
  }
}

/// Draws a dashed circle (dart:ui exposes no dash path effect).
void _drawDashedCircle(
  Canvas canvas,
  Offset center,
  double radius,
  Paint paint, {
  double dash = 2,
  double gap = 3,
}) {
  const fullCircle = math.pi * 2;
  var angle = 0.0;
  while (angle < fullCircle) {
    canvas.drawArc(
      .fromCircle(center: center, radius: radius),
      angle,
      math.min(dash / radius, fullCircle - angle),
      false,
      paint,
    );
    angle += (dash + gap) / radius;
  }
}

/// Stamped publisher mark variants for the Linen Cloth Hardcover, centered at
/// [center].
void _drawStampedEmblem(Canvas canvas, CoverRandom rand, Offset center, Color foil) {
  final strokePaint = _stroke(foil, 1.25)..strokeCap = .round;
  final fillPaint = Paint()
    ..color = foil.alphaPercent(90)
    ..style = .fill;

  switch (rand.nextInt(4)) {
    case 0: // 8-point faceted Compass Rose with cardinal ticks.
      const rMajor = 15.0;
      const rMinor = 8.5;
      const rInner = 3.5;
      for (var i = 0; i < 8; i++) {
        final isMajor = i.isEven;
        final r = isMajor ? rMajor : rMinor;
        final angle = i * math.pi / 4;
        final nextAngle = angle + math.pi / 8;
        final prevAngle = angle - math.pi / 8;

        final tipX = center.dx + r * math.sin(angle);
        final tipY = center.dy - r * math.cos(angle);
        final rightX = center.dx + rInner * math.sin(nextAngle);
        final rightY = center.dy - rInner * math.cos(nextAngle);
        final leftX = center.dx + rInner * math.sin(prevAngle);
        final leftY = center.dy - rInner * math.cos(prevAngle);

        final rightFacet = Path()
          ..moveTo(center.dx, center.dy)
          ..lineTo(tipX, tipY)
          ..lineTo(rightX, rightY)
          ..close();
        canvas.drawPath(rightFacet, fillPaint);

        final leftFacet = Path()
          ..moveTo(center.dx, center.dy)
          ..lineTo(tipX, tipY)
          ..lineTo(leftX, leftY)
          ..close();
        canvas.drawPath(leftFacet, _stroke(foil, 0.8));
      }
      canvas
        ..drawCircle(center, 1.8, fillPaint)
        ..drawLine(
          Offset(center.dx, center.dy - 17),
          Offset(center.dx, center.dy - 20),
          strokePaint,
        )
        ..drawLine(
          Offset(center.dx, center.dy + 17),
          Offset(center.dx, center.dy + 20),
          strokePaint,
        )
        ..drawLine(
          Offset(center.dx - 17, center.dy),
          Offset(center.dx - 20, center.dy),
          strokePaint,
        )
        ..drawLine(
          Offset(center.dx + 17, center.dy),
          Offset(center.dx + 20, center.dy),
          strokePaint,
        );

    case 1: // Classical Laurel Wreath with naturalistic paired leaves.
      canvas.drawCircle(Offset(center.dx, center.dy - 12), 2, fillPaint);
      final stemL = Path()
        ..moveTo(center.dx, center.dy - 10)
        ..quadraticBezierTo(center.dx - 14, center.dy - 2, center.dx - 11, center.dy + 12);
      final stemR = Path()
        ..moveTo(center.dx, center.dy - 10)
        ..quadraticBezierTo(center.dx + 14, center.dy - 2, center.dx + 11, center.dy + 12);
      canvas
        ..drawPath(stemL, strokePaint)
        ..drawPath(stemR, strokePaint);

      void drawLeaf(double x, double y, double angle, double scale) {
        canvas
          ..save()
          ..translate(x, y)
          ..rotate(angle);
        final leaf = Path()
          ..moveTo(0, 0)
          ..quadraticBezierTo(3.5 * scale, 3.5 * scale, 0, 7 * scale)
          ..quadraticBezierTo(-3.5 * scale, 3.5 * scale, 0, 0)
          ..close();
        canvas
          ..drawPath(leaf, fillPaint)
          ..restore();
      }

      drawLeaf(center.dx - 6, center.dy - 7, -0.7, 0.9);
      drawLeaf(center.dx - 11, center.dy - 1, -1.1, 0.95);
      drawLeaf(center.dx - 13, center.dy + 6, -1.5, 0.9);

      drawLeaf(center.dx + 6, center.dy - 7, 0.7, 0.9);
      drawLeaf(center.dx + 11, center.dy - 1, 1.1, 0.95);
      drawLeaf(center.dx + 13, center.dy + 6, 1.5, 0.9);

      final tie = Path()
        ..moveTo(center.dx - 8, center.dy + 14)
        ..quadraticBezierTo(center.dx, center.dy + 12, center.dx + 8, center.dy + 14);
      canvas.drawPath(tie, strokePaint..strokeWidth = 1.0);

    case 2: // Armillary Astrolabe sphere.
      canvas
        ..drawCircle(center, 12, strokePaint..strokeWidth = 1.3)
        ..save()
        ..translate(center.dx, center.dy)
        ..rotate(-math.pi / 6)
        ..drawOval(
          Rect.fromCenter(center: .zero, width: 24, height: 9),
          strokePaint..strokeWidth = 1.0,
        )
        ..restore()
        ..drawLine(
          Offset(center.dx - 16, center.dy),
          Offset(center.dx + 16, center.dy),
          strokePaint..strokeWidth = 1.0,
        )
        ..drawLine(
          Offset(center.dx, center.dy - 16),
          Offset(center.dx, center.dy + 16),
          strokePaint..strokeWidth = 1.0,
        )
        ..drawCircle(center, 2, fillPaint);

    default: // Armorial Seal / Heraldic Fleur-de-lis.
      canvas.drawCircle(center, 13, strokePaint..strokeWidth = 1.4);
      const numBeads = 16;
      for (var i = 0; i < numBeads; i++) {
        final a = i * 2 * math.pi / numBeads;
        canvas.drawCircle(
          Offset(center.dx + 10.5 * math.cos(a), center.dy + 10.5 * math.sin(a)),
          0.8,
          fillPaint,
        );
      }
      final centerPetal = Path()
        ..moveTo(center.dx, center.dy - 7)
        ..quadraticBezierTo(center.dx + 2.5, center.dy - 3, center.dx, center.dy + 1)
        ..quadraticBezierTo(center.dx - 2.5, center.dy - 3, center.dx, center.dy - 7)
        ..close();
      canvas.drawPath(centerPetal, fillPaint);
      final wingL = Path()
        ..moveTo(center.dx, center.dy)
        ..quadraticBezierTo(center.dx - 6, center.dy - 3, center.dx - 5.5, center.dy - 6)
        ..quadraticBezierTo(center.dx - 4, center.dy - 1, center.dx, center.dy + 1);
      final wingR = Path()
        ..moveTo(center.dx, center.dy)
        ..quadraticBezierTo(center.dx + 6, center.dy - 3, center.dx + 5.5, center.dy - 6)
        ..quadraticBezierTo(center.dx + 4, center.dy - 1, center.dx, center.dy + 1);
      canvas
        ..drawPath(wingL, strokePaint..strokeWidth = 1.1)
        ..drawPath(wingR, strokePaint..strokeWidth = 1.1)
        ..drawLine(
          Offset(center.dx - 4, center.dy + 1),
          Offset(center.dx + 4, center.dy + 1),
          strokePaint..strokeWidth = 1.5,
        )
        ..drawCircle(Offset(center.dx, center.dy + 4), 1.2, fillPaint);
  }
}

/// Template 0 — Linen Cloth Hardcover: diagonal linen crossweave with an
/// inset foil frame and one of four stamped emblems.
abstract final class LinenClothCover {
  static void draw(Canvas canvas, CoverRandom rand, String title, String author, bool isDark) {
    final pal = rand.pick(isDark ? _bookPalettesDark : _bookPalettesLight);

    _fillBackground(canvas, pal.cloth);
    CoverTextures.drawLinenWeave(canvas, pal.texture);

    canvas.drawRect(const .fromLTWH(15, 15, 270, 420), _stroke(pal.foil, 1.5, opacityPercent: 90));

    const emblemCenter = Offset(150, 84);
    _drawStampedEmblem(canvas, rand, emblemCenter, pal.foil);
    _drawRule(canvas, 150, 106, 32, 1.4, pal.foil);

    final titleConfig = TextPlacementConfig(
      width: 242,
      maxLines: 4,
      baseSize: 36,
      minSize: 18,
      lineHeight: 1.15,
      letterSpacing: 1.2,
      uppercase: true,
      centerY: 210,
      style: _cinzel(fontWeight: coverTitleWeight),
      color: pal.foil,
      perLineScale: true,
    );
    final titleRes = CoverTextEngine.fitText(rawText: title, config: titleConfig);
    CoverTextEngine.drawFittedText(canvas, result: titleRes, config: titleConfig, x: 150);

    final ruleY = titleRes.lastLineCenterY + (titleRes.fontSize * 1.15 * 0.9) + 22;
    _drawRule(canvas, 150, ruleY, 32, 1.4, pal.foil, opacityPercent: 65);

    final authorConfig = TextPlacementConfig(
      width: 232,
      maxLines: author.length > 13 || author.contains(RegExp(r'[\s_\-]')) ? 2 : 1,
      baseSize: 25,
      minSize: 16,
      lineHeight: 1.05,
      letterSpacing: 1.6,
      uppercase: true,
      centerY: ruleY + 28,
      style: _cinzel(fontWeight: coverAuthorWeight),
      color: pal.foil.alphaPercent(95),
    );
    final authorRes = CoverTextEngine.fitText(rawText: author, config: authorConfig);
    CoverTextEngine.drawFittedText(canvas, result: authorRes, config: authorConfig, x: 150);
  }
}

/// Template 1 — Quarter-Bound Leather: tooled morocco leather spine band
/// and matching leather corner tips with a large framed inset title card.
abstract final class QuarterBoundCover {
  static void draw(Canvas canvas, CoverRandom rand, String title, String author, bool isDark) {
    final pal = rand.pick(isDark ? _bookPalettesDark : _bookPalettesLight);
    final spineColor = isDark ? const Color(0xFF482D1F) : const Color(0xFF3E2419);

    _fillBackground(canvas, pal.cloth);
    CoverTextures.drawMoroccoLeather(canvas, pal.texture);

    // Spine leather wrap.
    canvas.drawRect(const .fromLTWH(0, 0, 44, 450), Paint()..color = spineColor);

    // Leather corner tips (half-binding style).
    final cornerTopRight = Path()
      ..moveTo(264, 0)
      ..lineTo(300, 0)
      ..lineTo(300, 36)
      ..close();
    final cornerBottomRight = Path()
      ..moveTo(264, 450)
      ..lineTo(300, 450)
      ..lineTo(300, 414)
      ..close();
    canvas
      ..drawPath(cornerTopRight, Paint()..color = spineColor)
      ..drawPath(cornerBottomRight, Paint()..color = spineColor)
      ..drawLine(
        const Offset(264, 0),
        const Offset(300, 36),
        _stroke(pal.foil, 1.2, opacityPercent: 80),
      )
      ..drawLine(
        const Offset(264, 450),
        const Offset(300, 414),
        _stroke(pal.foil, 1.2, opacityPercent: 80),
      );

    // Spine tooling: blind groove, gold fillet line, and saddle stitching.
    final blindGrooveColor = isDark ? const Color(0xFF26160F) : const Color(0xFF20120B);
    canvas
      ..drawLine(
        const Offset(41, 0),
        const Offset(41, 450),
        _stroke(blindGrooveColor, 1.6, opacityPercent: 60),
      )
      ..drawLine(
        const Offset(44, 0),
        const Offset(44, 450),
        _stroke(pal.foil, 1.5, opacityPercent: 85),
      );

    final stitchPaint = _stroke(pal.foil, 0.8, opacityPercent: 50);
    _drawDashedLine(canvas, const Offset(37, 0), const Offset(37, 450), stitchPaint);

    // Stamping ink: gold foil directly on cloth board.
    final labelInk = pal.foil;
    const clothCenterX = 172.0;

    // Top rosette fleuron.
    const rosetteCenter = Offset(clothCenterX, 80);
    canvas.drawCircle(rosetteCenter, 8, _stroke(labelInk, 1.1));
    for (var i = 0; i < 8; i++) {
      final a = i * math.pi / 4;
      canvas.drawCircle(
        Offset(rosetteCenter.dx + 5.2 * math.cos(a), rosetteCenter.dy + 5.2 * math.sin(a)),
        1.1,
        Paint()..color = labelInk,
      );
    }
    canvas.drawCircle(rosetteCenter, 2, Paint()..color = labelInk);

    final titleConfig = TextPlacementConfig(
      width: 236,
      maxLines: 4,
      baseSize: 34,
      minSize: 18,
      lineHeight: 1.15,
      letterSpacing: 1,
      uppercase: true,
      centerY: 210,
      style: _cinzel(fontWeight: coverTitleWeight),
      color: labelInk,
      perLineScale: true,
    );
    final titleRes = CoverTextEngine.fitText(rawText: title, config: titleConfig);
    CoverTextEngine.drawFittedText(canvas, result: titleRes, config: titleConfig, x: clothCenterX);

    final ruleY = titleRes.lastLineCenterY + (titleRes.fontSize * 1.15 * 0.9) + 20;
    _drawRule(canvas, clothCenterX, ruleY, 44, 1.4, labelInk);

    final authorConfig = TextPlacementConfig(
      width: 228,
      maxLines: author.length > 13 || author.contains(RegExp(r'[\s_\-]')) ? 2 : 1,
      baseSize: 24,
      minSize: 16,
      lineHeight: 1.05,
      letterSpacing: 1.6,
      uppercase: true,
      centerY: ruleY + 28,
      style: _cinzel(fontWeight: coverAuthorWeight),
      color: labelInk,
    );
    final authorRes = CoverTextEngine.fitText(rawText: author, config: authorConfig);
    CoverTextEngine.drawFittedText(
      canvas,
      result: authorRes,
      config: authorConfig,
      x: clothCenterX,
    );
  }
}

/// Template 2 — Gilded Corner Filigree: double hairline borders with Art
/// Nouveau corner cartouches and a printer's arabesque fleuron headpiece.
abstract final class CornerFiligreeCover {
  static void draw(Canvas canvas, CoverRandom rand, String title, String author, bool isDark) {
    final pal = rand.pick(isDark ? _bookPalettesDark : _bookPalettesLight);

    _fillBackground(canvas, pal.cloth);
    CoverTextures.drawLaidRib(canvas, pal.texture);
    canvas
      ..drawRect(const .fromLTWH(12, 12, 276, 426), _stroke(pal.foil, 1.4, opacityPercent: 88))
      ..drawRect(const .fromLTWH(18, 18, 264, 414), _stroke(pal.foil, 0.8, opacityPercent: 55));

    // Four Art Nouveau corner cartouches: flowing scrolled vines and leaf cusps.
    const corners = [
      (22.0, 22.0, 1.0, 1.0),
      (278.0, 22.0, -1.0, 1.0),
      (278.0, 428.0, -1.0, -1.0),
      (22.0, 428.0, 1.0, -1.0),
    ];
    for (final (x, y, sx, sy) in corners) {
      final vine = Path()
        ..moveTo(x + 36 * sx, y)
        ..quadraticBezierTo(x + 5 * sx, y, x, y + 5 * sy)
        ..lineTo(x, y + 36 * sy);
      canvas
        ..drawPath(vine, _stroke(pal.foil, 1.3))
        ..drawCircle(Offset(x + 36 * sx, y), 1.5, Paint()..color = pal.foil)
        ..drawCircle(Offset(x, y + 36 * sy), 1.5, Paint()..color = pal.foil);

      final cusp = Path()
        ..moveTo(x + 16 * sx, y)
        ..quadraticBezierTo(x + 12 * sx, y + 12 * sy, x, y + 16 * sy)
        ..quadraticBezierTo(x + 8 * sx, y + 8 * sy, x + 16 * sx, y)
        ..close();
      canvas
        ..drawPath(cusp, Paint()..color = pal.foil.alphaPercent(90))
        ..drawCircle(Offset(x + 20 * sx, y + 20 * sy), 1.8, Paint()..color = pal.foil);
    }

    // Printer's arabesque fleuron headpiece.
    const headpieceCenter = Offset(150, 84);
    final bud = Path()
      ..moveTo(headpieceCenter.dx, headpieceCenter.dy - 6)
      ..lineTo(headpieceCenter.dx + 3.5, headpieceCenter.dy)
      ..lineTo(headpieceCenter.dx, headpieceCenter.dy + 6)
      ..lineTo(headpieceCenter.dx - 3.5, headpieceCenter.dy)
      ..close();
    canvas.drawPath(bud, Paint()..color = pal.foil);

    final voluteL = Path()
      ..moveTo(headpieceCenter.dx - 4, headpieceCenter.dy)
      ..cubicTo(
        headpieceCenter.dx - 14,
        headpieceCenter.dy - 7,
        headpieceCenter.dx - 26,
        headpieceCenter.dy + 7,
        headpieceCenter.dx - 38,
        headpieceCenter.dy,
      )
      ..cubicTo(
        headpieceCenter.dx - 46,
        headpieceCenter.dy - 5,
        headpieceCenter.dx - 52,
        headpieceCenter.dy + 3,
        headpieceCenter.dx - 54,
        headpieceCenter.dy,
      );
    final voluteR = Path()
      ..moveTo(headpieceCenter.dx + 4, headpieceCenter.dy)
      ..cubicTo(
        headpieceCenter.dx + 14,
        headpieceCenter.dy - 7,
        headpieceCenter.dx + 26,
        headpieceCenter.dy + 7,
        headpieceCenter.dx + 38,
        headpieceCenter.dy,
      )
      ..cubicTo(
        headpieceCenter.dx + 46,
        headpieceCenter.dy - 5,
        headpieceCenter.dx + 52,
        headpieceCenter.dy + 3,
        headpieceCenter.dx + 54,
        headpieceCenter.dy,
      );
    canvas
      ..drawPath(voluteL, _stroke(pal.foil, 1.2))
      ..drawPath(voluteR, _stroke(pal.foil, 1.2))
      ..drawCircle(
        Offset(headpieceCenter.dx - 56, headpieceCenter.dy),
        1.8,
        Paint()..color = pal.foil,
      )
      ..drawCircle(
        Offset(headpieceCenter.dx + 56, headpieceCenter.dy),
        1.8,
        Paint()..color = pal.foil,
      )
      ..drawCircle(
        Offset(headpieceCenter.dx - 24, headpieceCenter.dy - 2.5),
        1.3,
        Paint()..color = pal.foil,
      )
      ..drawCircle(
        Offset(headpieceCenter.dx + 24, headpieceCenter.dy - 2.5),
        1.3,
        Paint()..color = pal.foil,
      );

    final titleConfig = TextPlacementConfig(
      width: 236,
      maxLines: 4,
      baseSize: 36,
      minSize: 18,
      lineHeight: 1.18,
      letterSpacing: 1.2,
      uppercase: true,
      centerY: 212,
      style: _cinzel(fontWeight: coverTitleWeight),
      color: pal.foil,
      perLineScale: true,
    );
    final titleRes = CoverTextEngine.fitText(rawText: title, config: titleConfig);
    CoverTextEngine.drawFittedText(canvas, result: titleRes, config: titleConfig, x: 150);

    final ruleY = titleRes.lastLineCenterY + (titleRes.fontSize * 1.18 * 0.9) + 22;
    _drawRule(canvas, 150, ruleY, 50, 1.4, pal.foil);

    final authorConfig = TextPlacementConfig(
      width: 226,
      maxLines: author.length > 13 || author.contains(RegExp(r'[\s_\-]')) ? 2 : 1,
      baseSize: 25,
      minSize: 16,
      lineHeight: 1.05,
      letterSpacing: 1.6,
      uppercase: true,
      centerY: ruleY + 28,
      style: _cinzel(fontWeight: coverAuthorWeight),
      color: pal.foil,
    );
    final authorRes = CoverTextEngine.fitText(rawText: author, config: authorConfig);
    CoverTextEngine.drawFittedText(canvas, result: authorRes, config: authorConfig, x: 150);
  }
}

/// Template 3 — Fine Press Medallion: sunburst circular medallion holding
/// the title's initial over diamond buckram cloth.
abstract final class FinePressMedallionCover {
  static void draw(Canvas canvas, CoverRandom rand, String title, String author, bool isDark) {
    final pal = rand.pick(isDark ? _bookPalettesDark : _bookPalettesLight);

    _fillBackground(canvas, pal.cloth);
    CoverTextures.drawDiamondBuckram(canvas, pal.texture);

    canvas.drawRect(const .fromLTWH(16, 16, 268, 418), _stroke(pal.foil, 1.4, opacityPercent: 85));

    // Top sunburst medallion.
    const medallionCenter = Offset(150, 84);

    // 16-point radiant sunburst collar rays.
    const numRays = 16;
    for (var i = 0; i < numRays; i++) {
      final a = i * 2 * math.pi / numRays;
      final dx = math.cos(a);
      final dy = math.sin(a);
      canvas.drawLine(
        Offset(medallionCenter.dx + 29 * dx, medallionCenter.dy + 29 * dy),
        Offset(medallionCenter.dx + 34 * dx, medallionCenter.dy + 34 * dy),
        _stroke(pal.foil, 1.2, opacityPercent: 90),
      );
    }

    canvas.drawCircle(medallionCenter, 28, _stroke(pal.foil, 1.5));
    _drawDashedCircle(canvas, medallionCenter, 23.5, _stroke(pal.foil, 0.9), dash: 2.5, gap: 2.5);

    // Flanking horizontal ornament rules with diamond terminals.
    canvas
      ..drawLine(
        const Offset(65, 84),
        const Offset(108, 84),
        _stroke(pal.foil, 1.2, opacityPercent: 80),
      )
      ..drawLine(
        const Offset(192, 84),
        const Offset(235, 84),
        _stroke(pal.foil, 1.2, opacityPercent: 80),
      );
    final termL = Path()
      ..moveTo(65, 81)
      ..lineTo(68, 84)
      ..lineTo(65, 87)
      ..lineTo(62, 84)
      ..close();
    final termR = Path()
      ..moveTo(235, 81)
      ..lineTo(238, 84)
      ..lineTo(235, 87)
      ..lineTo(232, 84)
      ..close();
    canvas
      ..drawPath(termL, Paint()..color = pal.foil)
      ..drawPath(termR, Paint()..color = pal.foil);

    final initialPainter = TextPainter(
      text: TextSpan(
        text: _initial(title),
        style: _cinzel(fontSize: 26, fontWeight: coverTitleWeight).copyWith(color: pal.foil),
      ),
      textDirection: .ltr,
    )..layout();
    initialPainter.paint(
      canvas,
      Offset(
        medallionCenter.dx - (initialPainter.width / 2),
        medallionCenter.dy - (initialPainter.height / 2),
      ),
    );

    final titleConfig = TextPlacementConfig(
      width: 242,
      maxLines: 4,
      baseSize: 36,
      minSize: 18,
      lineHeight: 1.15,
      letterSpacing: 1.2,
      uppercase: true,
      centerY: 215,
      style: _cinzel(fontWeight: coverTitleWeight),
      color: pal.foil,
      perLineScale: true,
    );
    final titleRes = CoverTextEngine.fitText(rawText: title, config: titleConfig);
    CoverTextEngine.drawFittedText(canvas, result: titleRes, config: titleConfig, x: 150);

    final ruleY = titleRes.lastLineCenterY + (titleRes.fontSize * 1.15 * 0.9) + 20;
    _drawRule(canvas, 150, ruleY, 32, 1.4, pal.foil, opacityPercent: 65);

    final authorConfig = TextPlacementConfig(
      width: 232,
      maxLines: author.length > 13 || author.contains(RegExp(r'[\s_\-]')) ? 2 : 1,
      baseSize: 25,
      minSize: 16,
      lineHeight: 1.05,
      letterSpacing: 1.6,
      uppercase: true,
      centerY: ruleY + 28,
      style: _cinzel(fontWeight: coverAuthorWeight),
      color: pal.foil,
    );
    final authorRes = CoverTextEngine.fitText(rawText: author, config: authorConfig);
    CoverTextEngine.drawFittedText(canvas, result: authorRes, config: authorConfig, x: 150);
  }
}

/// Template 4 — Debossed Heritage Panel: tactile blind-debossed sunken field
/// with bevel shading and a faceted Oxford header diamond on herringbone twill.
abstract final class DebossedHeritageCover {
  static void draw(Canvas canvas, CoverRandom rand, String title, String author, bool isDark) {
    final pal = rand.pick(isDark ? _bookPalettesDark : _bookPalettesLight);
    final shadowColor = isDark ? const Color(0xFF100B08) : const Color(0xFF261D16);

    _fillBackground(canvas, pal.cloth);
    CoverTextures.drawHerringboneTwill(canvas, pal.texture);

    // Sunken inner field with 3D tactile deboss bevel shading.
    canvas
      ..drawRRect(
        RRect.fromRectAndRadius(const .fromLTWH(18, 18, 264, 414), const .circular(3)),
        Paint()..color = shadowColor.alphaPercent(22),
      )
      // Top and left recessed lip (ambient overhead shadow).
      ..drawLine(
        const Offset(18, 19),
        const Offset(282, 19),
        _stroke(shadowColor, 2, opacityPercent: 65),
      )
      ..drawLine(
        const Offset(19, 18),
        const Offset(19, 432),
        _stroke(shadowColor, 2, opacityPercent: 65),
      )
      // Bottom and right recessed bevel (ambient highlight sheen).
      ..drawLine(
        const Offset(19, 432),
        const Offset(282, 432),
        _stroke(pal.foil, 1, opacityPercent: 35),
      )
      ..drawLine(
        const Offset(282, 19),
        const Offset(282, 432),
        _stroke(pal.foil, 1, opacityPercent: 35),
      )
      // Inner gold hairline frame.
      ..drawRRect(
        RRect.fromRectAndRadius(const .fromLTWH(24, 24, 252, 402), const .circular(2)),
        _stroke(pal.foil, 1.1, opacityPercent: 85),
      )
      // Header diamond ornament: faceted Oxford diamond with wing rules and pearls.
      ..drawLine(
        const Offset(105, 84),
        const Offset(195, 84),
        _stroke(pal.foil, 1.2, opacityPercent: 80),
      );
    final diamond = Path()
      ..moveTo(150, 74)
      ..lineTo(160, 84)
      ..lineTo(150, 94)
      ..lineTo(140, 84)
      ..close();
    canvas.drawPath(diamond, Paint()..color = pal.foil);
    final innerDiamond = Path()
      ..moveTo(150, 77)
      ..lineTo(157, 84)
      ..lineTo(150, 91)
      ..lineTo(143, 84)
      ..close();
    canvas
      ..drawPath(innerDiamond, Paint()..color = pal.cloth)
      ..drawCircle(const Offset(150, 84), 1.8, Paint()..color = pal.foil)
      ..drawCircle(const Offset(100, 84), 1.6, Paint()..color = pal.foil)
      ..drawCircle(const Offset(200, 84), 1.6, Paint()..color = pal.foil);

    final titleConfig = TextPlacementConfig(
      width: 234,
      maxLines: 4,
      baseSize: 36,
      minSize: 18,
      lineHeight: 1.15,
      letterSpacing: 1.2,
      uppercase: true,
      centerY: 212,
      style: _cinzel(fontWeight: coverTitleWeight),
      color: pal.foil,
      perLineScale: true,
    );
    final titleRes = CoverTextEngine.fitText(rawText: title, config: titleConfig);
    CoverTextEngine.drawFittedText(canvas, result: titleRes, config: titleConfig, x: 150);

    final ruleY = titleRes.lastLineCenterY + (titleRes.fontSize * 1.15 * 0.9) + 22;
    _drawRule(canvas, 150, ruleY, 32, 1.4, pal.foil, opacityPercent: 70);

    final authorConfig = TextPlacementConfig(
      width: 224,
      maxLines: author.length > 13 || author.contains(RegExp(r'[\s_\-]')) ? 2 : 1,
      baseSize: 25,
      minSize: 16,
      lineHeight: 1.05,
      letterSpacing: 1.6,
      uppercase: true,
      centerY: ruleY + 28,
      style: _cinzel(fontWeight: coverAuthorWeight),
      color: pal.foil,
    );
    final authorRes = CoverTextEngine.fitText(rawText: author, config: authorConfig);
    CoverTextEngine.drawFittedText(canvas, result: authorRes, config: authorConfig, x: 150);
  }
}

/// Template 5 — Celestial Starline: astrolabe celestial dome arcs with
/// degree tick marks, radiant rays, and diamond starbursts over moiré silk.
abstract final class CelestialStarlineCover {
  static void draw(Canvas canvas, CoverRandom rand, String title, String author, bool isDark) {
    final pal = rand.pick(isDark ? _bookPalettesDark : _bookPalettesLight);

    _fillBackground(canvas, pal.cloth);
    CoverTextures.drawMoireSilk(canvas, pal.texture);

    canvas.drawRect(const .fromLTWH(15, 15, 270, 420), _stroke(pal.foil, 1.3, opacityPercent: 88));

    // Celestial astrolabe dome, clipped to the upper hemisphere.
    const domeCenter = Offset(150, 138);
    canvas
      ..save()
      ..clipRect(const .fromLTWH(0, 0, coverCanvasWidth, 140));

    const domeArcs = [(90.0, 1.4), (68.0, 0.9), (48.0, 0.9), (28.0, 0.9)];
    for (final (radius, strokeWidth) in domeArcs) {
      canvas.drawCircle(domeCenter, radius, _stroke(pal.foil, strokeWidth));
    }

    // 13 astronomical degree tick marks along the outer dome arc (0°..180°).
    for (var deg = 0; deg <= 180; deg += 15) {
      final rad = deg * math.pi / 180;
      final dx = -math.cos(rad);
      final dy = -math.sin(rad);
      canvas.drawLine(
        Offset(domeCenter.dx + 86 * dx, domeCenter.dy + 86 * dy),
        Offset(domeCenter.dx + 90 * dx, domeCenter.dy + 90 * dy),
        _stroke(pal.foil, 1, opacityPercent: 75),
      );
    }

    // Seven radiant rays at -60°..60° from vertical.
    for (final degrees in const [-60.0, -40.0, -20.0, 0.0, 20.0, 40.0, 60.0]) {
      final angle = degrees * math.pi / 180;
      final dx = math.sin(angle);
      final dy = -math.cos(angle);
      canvas.drawLine(
        Offset(domeCenter.dx + 14 * dx, domeCenter.dy + 14 * dy),
        Offset(domeCenter.dx + 88 * dx, domeCenter.dy + 88 * dy),
        _stroke(pal.foil, 1, opacityPercent: 80),
      );
    }

    // 4-point diamond starbursts (glints).
    void drawStar(double cx, double cy, double r, double w) {
      final star = Path()
        ..moveTo(cx, cy - r)
        ..quadraticBezierTo(cx, cy, cx + w, cy)
        ..quadraticBezierTo(cx, cy, cx, cy + r)
        ..quadraticBezierTo(cx, cy, cx - w, cy)
        ..quadraticBezierTo(cx, cy, cx, cy - r)
        ..close();
      canvas
        ..drawPath(star, Paint()..color = pal.foil)
        ..drawCircle(Offset(cx, cy), 1, Paint()..color = pal.cloth);
    }

    drawStar(150, 74, 7, 2.4);
    drawStar(112, 94, 5, 1.8);
    drawStar(188, 94, 5, 1.8);
    canvas
      ..drawCircle(const Offset(82, 114), 1.6, Paint()..color = pal.foil)
      ..drawCircle(const Offset(218, 114), 1.6, Paint()..color = pal.foil)
      ..restore()
      // Horizon line below the dome.
      ..drawLine(
        const Offset(36, 144),
        const Offset(264, 144),
        _stroke(pal.foil, 1.2, opacityPercent: 80),
      );

    final titleConfig = TextPlacementConfig(
      width: 236,
      maxLines: 4,
      baseSize: 36,
      minSize: 18,
      lineHeight: 1.15,
      letterSpacing: 1.2,
      uppercase: true,
      centerY: 236,
      style: _cinzel(fontWeight: coverTitleWeight),
      color: pal.foil,
      perLineScale: true,
    );
    final titleRes = CoverTextEngine.fitText(rawText: title, config: titleConfig);
    CoverTextEngine.drawFittedText(canvas, result: titleRes, config: titleConfig, x: 150);

    final ruleY = titleRes.lastLineCenterY + (titleRes.fontSize * 1.15 * 0.9) + 20;
    _drawRule(canvas, 150, ruleY, 32, 1.4, pal.foil, opacityPercent: 70);

    final authorConfig = TextPlacementConfig(
      width: 226,
      maxLines: author.length > 13 || author.contains(RegExp(r'[\s_\-]')) ? 2 : 1,
      baseSize: 25,
      minSize: 16,
      lineHeight: 1.05,
      letterSpacing: 1.6,
      uppercase: true,
      centerY: ruleY + 28,
      style: _cinzel(fontWeight: coverAuthorWeight),
      color: pal.foil,
    );
    final authorRes = CoverTextEngine.fitText(rawText: author, config: authorConfig);
    CoverTextEngine.drawFittedText(canvas, result: authorRes, config: authorConfig, x: 150);
  }
}
