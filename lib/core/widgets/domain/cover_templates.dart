import 'dart:math' as math;

import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import 'cover_engine.dart';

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
/// scheme (Cinzel 700/400) and a shared bookcloth/foil palette system.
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
      path.moveTo(x, 0);
      path.lineTo(x + 450, coverCanvasHeight);
      path.moveTo(x + 450, 0);
      path.lineTo(x, coverCanvasHeight);
    }
    return path;
  }();

  static final Path _moroccoLeatherPath = () {
    final path = Path();
    for (double y = 0; y < coverCanvasHeight; y += 14) {
      for (double x = 0; x < coverCanvasWidth; x += 14) {
        path.addOval(Rect.fromCircle(center: Offset(x + 3, y + 3), radius: 1.4));
        path.addOval(Rect.fromCircle(center: Offset(x + 10, y + 4), radius: 1.1));
        path.addOval(Rect.fromCircle(center: Offset(x + 7, y + 8), radius: 1.5));
        path.addOval(Rect.fromCircle(center: Offset(x + 2, y + 11), radius: 1.2));
        path.addOval(Rect.fromCircle(center: Offset(x + 11, y + 11), radius: 1.4));
      }
    }
    return path;
  }();

  static final Path _laidRibPath = () {
    final path = Path();
    for (double y = 0; y < coverCanvasHeight; y += 6) {
      path.moveTo(0, y);
      path.lineTo(coverCanvasWidth, y);
    }
    return path;
  }();

  static final Path _laidChainPath = () {
    final path = Path();
    for (double x = 0; x < coverCanvasWidth; x += 20) {
      path.moveTo(x, 0);
      path.lineTo(x, coverCanvasHeight);
    }
    return path;
  }();

  static final Path _diamondBuckramPath = () {
    final path = Path();
    for (double y = 0; y < coverCanvasHeight; y += 12) {
      for (double x = 0; x < coverCanvasWidth; x += 12) {
        path.moveTo(x + 6, y);
        path.lineTo(x + 12, y + 6);
        path.lineTo(x + 6, y + 12);
        path.lineTo(x, y + 6);
        path.close();
      }
    }
    return path;
  }();

  static final Path _herringboneTwillPath = () {
    final path = Path();
    for (double y = 0; y < coverCanvasHeight; y += 12) {
      for (double x = 0; x < coverCanvasWidth; x += 12) {
        path.moveTo(x, y);
        path.lineTo(x + 6, y + 6);
        path.lineTo(x + 12, y);
        path.moveTo(x, y + 12);
        path.lineTo(x + 6, y + 6);
        path.lineTo(x + 12, y + 12);
      }
    }
    return path;
  }();

  static final Path _moireSilkPath = () {
    final path = Path();
    for (double y = 0; y < coverCanvasHeight; y += 20) {
      for (double x = 0; x < coverCanvasWidth; x += 20) {
        path.moveTo(x, y + 5);
        path.quadraticBezierTo(x + 10, y, x + 20, y + 5);
        path.moveTo(x, y + 15);
        path.quadraticBezierTo(x + 10, y + 10, x + 20, y + 15);
      }
    }
    return path;
  }();

  /// 1. Linen Crossweave (Linen Cloth Hardcover).
  static void drawLinenWeave(Canvas canvas, Color color) {
    final paint = Paint()
      ..color = color.alphaPercent(46)
      ..strokeWidth = 0.9
      ..style = .stroke;
    canvas.drawPath(_linenWeavePath, paint);
  }

  /// 2. Morocco Pebble Leather (Quarter-Bound Leather).
  static void drawMoroccoLeather(Canvas canvas, Color color) {
    final paint = Paint()
      ..color = color.alphaPercent(38)
      ..style = .fill;
    canvas.drawPath(_moroccoLeatherPath, paint);
  }

  /// 3. Laid Antique Rib (Gilded Corner Filigree).
  static void drawLaidRib(Canvas canvas, Color color) {
    final ribPaint = Paint()
      ..color = color.alphaPercent(30)
      ..strokeWidth = 0.8;
    final chainPaint = Paint()
      ..color = color.alphaPercent(18)
      ..strokeWidth = 0.5;

    canvas.drawPath(_laidRibPath, ribPaint);
    canvas.drawPath(_laidChainPath, chainPaint);
  }

  /// 4. Diamond Buckram (Fine Press Medallion).
  static void drawDiamondBuckram(Canvas canvas, Color color) {
    final paint = Paint()
      ..color = color.alphaPercent(40)
      ..strokeWidth = 0.9
      ..style = .stroke;
    canvas.drawPath(_diamondBuckramPath, paint);
  }

  /// 5. Herringbone Canvas Twill (Debossed Heritage Panel).
  static void drawHerringboneTwill(Canvas canvas, Color color) {
    final paint = Paint()
      ..color = color.alphaPercent(36)
      ..strokeWidth = 1.0
      ..style = .stroke;
    canvas.drawPath(_herringboneTwillPath, paint);
  }

  /// 6. Moiré Silk Watermark (Celestial Starline).
  static void drawMoireSilk(Canvas canvas, Color color) {
    final paint = Paint()
      ..color = color.alphaPercent(30)
      ..strokeWidth = 1.0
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
FontWeight coverAuthorWeight = .w400;

TextStyle _cinzel({double? fontSize, double? letterSpacing, FontWeight? fontWeight}) => TextStyle(
  fontFamily: coverFontFamily,
  fontWeight: fontWeight ?? .w400,
  fontSize: fontSize,
  letterSpacing: letterSpacing,
);

String _initial(String text) =>
    text.trim().isNotEmpty ? text.trim().substring(0, 1).toUpperCase() : '?';

/// Ink color for stamping on a light label card: the darker of the palette's
/// cloth and foil. Pale foil on a cream/white card is illegible, so classic
/// editions stamp the label in the cloth color; the ivory-parchment palette
/// is the exception (light cloth, dark red foil).
Color _labelInk(_BookPalette pal) =>
    pal.cloth.computeLuminance() <= pal.foil.computeLuminance() ? pal.cloth : pal.foil;

Paint _stroke(Color color, double strokeWidth, {double opacityPercent = 100}) => Paint()
  ..color = color.alphaPercent(opacityPercent)
  ..style = .stroke
  ..strokeWidth = strokeWidth;

/// Draws a short centered foil rule (ornament divider).
void _drawRule(
  Canvas canvas,
  double centerX,
  double y,
  double width,
  double height,
  Color foil, {
  double opacityPercent = 70,
}) {
  canvas.drawRect(
    .fromLTWH(centerX - width / 2, y, width, height),
    Paint()..color = foil.alphaPercent(opacityPercent),
  );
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

/// Stamped emblem variants for the Linen Cloth Hardcover, centered at
/// [center].
void _drawStampedEmblem(Canvas canvas, CoverRandom rand, Offset center, Color foil) {
  final paint = _stroke(foil, 1.3)..strokeCap = .round;

  switch (rand.nextInt(4)) {
    case 0: // Compass diamond + tick marks.
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(math.pi / 4);
      canvas.drawRect(.fromCenter(center: .zero, width: 14, height: 14), paint);
      canvas.restore();
      canvas.drawCircle(center, 1.5, Paint()..color = foil);
      canvas.drawLine(Offset(center.dx, center.dy - 15), Offset(center.dx, center.dy - 11), paint);
      canvas.drawLine(Offset(center.dx, center.dy + 11), Offset(center.dx, center.dy + 15), paint);
      canvas.drawLine(Offset(center.dx - 15, center.dy), Offset(center.dx - 11, center.dy), paint);
      canvas.drawLine(Offset(center.dx + 11, center.dy), Offset(center.dx + 15, center.dy), paint);
    case 1: // Classical laurel sprig.
      canvas.drawCircle(Offset(center.dx, center.dy - 8), 3, paint);
      final sprigL = Path()
        ..moveTo(center.dx, center.dy - 4)
        ..quadraticBezierTo(center.dx - 8, center.dy + 4, center.dx - 12, center.dy + 10);
      final sprigR = Path()
        ..moveTo(center.dx, center.dy - 4)
        ..quadraticBezierTo(center.dx + 8, center.dy + 4, center.dx + 12, center.dy + 10);
      canvas.drawPath(sprigL, paint);
      canvas.drawPath(sprigR, paint);
    case 2: // Astrolabe circle cross.
      canvas.drawCircle(center, 10, paint);
      canvas.drawLine(Offset(center.dx - 14, center.dy), Offset(center.dx + 14, center.dy), paint);
      canvas.drawLine(Offset(center.dx, center.dy - 14), Offset(center.dx, center.dy + 14), paint);
      canvas.drawCircle(center, 1.4, Paint()..color = foil);
    default: // Classic wax seal.
      canvas.drawCircle(center, 10, paint);
      canvas.drawLine(Offset(center.dx - 7, center.dy), Offset(center.dx + 7, center.dy), paint);
      canvas.drawCircle(Offset(center.dx, center.dy - 4.5), 1.2, Paint()..color = foil);
      canvas.drawCircle(Offset(center.dx, center.dy + 4.5), 1.2, Paint()..color = foil);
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
    _drawRule(canvas, 150, 106, 30, 1.2, pal.foil, opacityPercent: 70);

    final titleConfig = TextPlacementConfig(
      width: 242,
      maxLines: 4,
      baseSize: 36,
      minSize: 28,
      lineHeight: 1.15,
      letterSpacing: 1.2,
      uppercase: true,
      centerY: 210,
      style: _cinzel(fontWeight: coverTitleWeight),
      color: pal.foil,
    );
    final titleRes = CoverTextEngine.fitText(rawText: title, config: titleConfig);
    CoverTextEngine.drawFittedText(canvas, result: titleRes, config: titleConfig, x: 150);

    final ruleY = titleRes.lastLineCenterY + (titleRes.fontSize * 1.15 * 0.9) + 22;
    _drawRule(canvas, 150, ruleY, 30, 1.2, pal.foil, opacityPercent: 60);

    final authorConfig = TextPlacementConfig(
      width: 232,
      maxLines: 1,
      baseSize: 25,
      minSize: 21,
      lineHeight: 1.0,
      letterSpacing: 1.6,
      uppercase: true,
      centerY: ruleY + 30,
      style: _cinzel(fontWeight: coverAuthorWeight),
      color: pal.foil.alphaPercent(95),
    );
    final authorRes = CoverTextEngine.fitText(rawText: author, config: authorConfig);
    CoverTextEngine.drawFittedText(canvas, result: authorRes, config: authorConfig, x: 150);
  }
}

/// Template 1 — Quarter-Bound Leather: tooled leather spine band on the
/// left with a large framed inset title card.
abstract final class QuarterBoundCover {
  static void draw(Canvas canvas, CoverRandom rand, String title, String author, bool isDark) {
    final pal = rand.pick(isDark ? _bookPalettesDark : _bookPalettesLight);
    final spineColor = isDark ? const Color(0xFF171310) : const Color(0xFF1A120E);

    _fillBackground(canvas, pal.cloth);
    CoverTextures.drawMoroccoLeather(canvas, pal.texture);

    canvas.drawRect(const .fromLTWH(0, 0, 32, 450), Paint()..color = spineColor);
    canvas.drawLine(
      const Offset(32, 0),
      const Offset(32, 450),
      _stroke(pal.foil, 1.6, opacityPercent: 85),
    );

    final stitchPaint = _stroke(pal.foil, 0.8, opacityPercent: 50);
    _drawDashedLine(canvas, const Offset(28, 0), const Offset(28, 450), stitchPaint);

    canvas.drawRRect(
      RRect.fromRectAndRadius(const .fromLTWH(46, 40, 240, 370), const .circular(2)),
      // Dark mode keeps the label card dark leather, not cream; light mode
      // uses the near-white label stock with dark stamping ink.
      Paint()..color = isDark ? const Color(0xFF1B1712) : pal.labelBg,
    );

    // Stamping ink: gold foil on the dark card, dark ink on the cream card.
    final labelInk = isDark ? pal.foil : _labelInk(pal);
    canvas.drawRect(const .fromLTWH(52, 46, 228, 358), _stroke(labelInk, 1.2, opacityPercent: 85));

    // Top rosette.
    const rosetteCenter = Offset(166, 84);
    canvas.drawCircle(rosetteCenter, 6, _stroke(labelInk, 1.2));
    canvas.drawCircle(rosetteCenter, 2, Paint()..color = labelInk);

    final titleConfig = TextPlacementConfig(
      width: 208,
      maxLines: 4,
      baseSize: 34,
      minSize: 27,
      lineHeight: 1.15,
      letterSpacing: 1.0,
      uppercase: true,
      centerY: 210,
      style: _cinzel(fontWeight: coverTitleWeight),
      color: labelInk,
    );
    final titleRes = CoverTextEngine.fitText(rawText: title, config: titleConfig);
    CoverTextEngine.drawFittedText(canvas, result: titleRes, config: titleConfig, x: 166);

    final ruleY = titleRes.lastLineCenterY + (titleRes.fontSize * 1.15 * 0.9) + 20;
    _drawRule(canvas, 166, ruleY, 44, 1.2, labelInk, opacityPercent: 70);

    final authorConfig = TextPlacementConfig(
      width: 204,
      maxLines: 1,
      baseSize: 24,
      minSize: 21,
      lineHeight: 1.0,
      letterSpacing: 1.6,
      uppercase: true,
      centerY: ruleY + 30,
      style: _cinzel(fontWeight: coverAuthorWeight),
      color: labelInk,
    );
    final authorRes = CoverTextEngine.fitText(rawText: author, config: authorConfig);
    CoverTextEngine.drawFittedText(canvas, result: authorRes, config: authorConfig, x: 166);
  }
}

/// Template 2 — Gilded Corner Filigree: double hairline borders with Art
/// Nouveau corner brackets and a floral headpiece on laid paper.
abstract final class CornerFiligreeCover {
  static void draw(Canvas canvas, CoverRandom rand, String title, String author, bool isDark) {
    final pal = rand.pick(isDark ? _bookPalettesDark : _bookPalettesLight);

    _fillBackground(canvas, pal.cloth);
    CoverTextures.drawLaidRib(canvas, pal.texture);

    canvas.drawRect(const .fromLTWH(12, 12, 276, 426), _stroke(pal.foil, 1.4, opacityPercent: 88));
    canvas.drawRect(const .fromLTWH(18, 18, 264, 414), _stroke(pal.foil, 0.8, opacityPercent: 55));

    // Four ornate corner brackets: L lines, filled corner triangle, dot.
    const corners = [
      (22.0, 22.0, 1.0, 1.0),
      (278.0, 22.0, -1.0, 1.0),
      (278.0, 428.0, -1.0, -1.0),
      (22.0, 428.0, 1.0, -1.0),
    ];
    for (final (x, y, sx, sy) in corners) {
      canvas.drawLine(Offset(x, y), Offset(x + 30 * sx, y), _stroke(pal.foil, 1.4));
      canvas.drawLine(Offset(x, y), Offset(x, y + 30 * sy), _stroke(pal.foil, 1.4));
      canvas.drawPath(
        Path()
          ..moveTo(x, y)
          ..lineTo(x + 14 * sx, y)
          ..lineTo(x, y + 14 * sy)
          ..close(),
        Paint()..color = pal.foil.alphaPercent(90),
      );
      canvas.drawCircle(Offset(x + 18 * sx, y + 18 * sy), 1.6, Paint()..color = pal.foil);
    }

    // Floral headpiece: central dot, dual flanking arcs, leaf dots.
    canvas.drawCircle(const Offset(150, 84), 2.5, Paint()..color = pal.foil);
    canvas.drawArc(
      .fromCircle(center: const Offset(132, 84), radius: 14),
      math.pi * 0.5,
      math.pi,
      false,
      _stroke(pal.foil, 1.1),
    );
    canvas.drawArc(
      .fromCircle(center: const Offset(168, 84), radius: 14),
      -math.pi * 0.5,
      math.pi,
      false,
      _stroke(pal.foil, 1.1),
    );
    canvas.drawCircle(const Offset(108, 84), 1.7, Paint()..color = pal.foil);
    canvas.drawCircle(const Offset(192, 84), 1.7, Paint()..color = pal.foil);

    final titleConfig = TextPlacementConfig(
      width: 236,
      maxLines: 4,
      baseSize: 36,
      minSize: 28,
      lineHeight: 1.18,
      letterSpacing: 1.2,
      uppercase: true,
      centerY: 212,
      style: _cinzel(fontWeight: coverTitleWeight),
      color: pal.foil,
    );
    final titleRes = CoverTextEngine.fitText(rawText: title, config: titleConfig);
    CoverTextEngine.drawFittedText(canvas, result: titleRes, config: titleConfig, x: 150);

    final ruleY = titleRes.lastLineCenterY + (titleRes.fontSize * 1.18 * 0.9) + 22;
    _drawRule(canvas, 150, ruleY, 50, 1.2, pal.foil, opacityPercent: 70);

    final authorConfig = TextPlacementConfig(
      width: 226,
      maxLines: 1,
      baseSize: 25,
      minSize: 21,
      lineHeight: 1.0,
      letterSpacing: 1.6,
      uppercase: true,
      centerY: ruleY + 30,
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
    canvas.drawCircle(medallionCenter, 28, _stroke(pal.foil, 1.6));
    _drawDashedCircle(canvas, medallionCenter, 24.5, _stroke(pal.foil, 0.8));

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
      minSize: 28,
      lineHeight: 1.15,
      letterSpacing: 1.2,
      uppercase: true,
      centerY: 215,
      style: _cinzel(fontWeight: coverTitleWeight),
      color: pal.foil,
    );
    final titleRes = CoverTextEngine.fitText(rawText: title, config: titleConfig);
    CoverTextEngine.drawFittedText(canvas, result: titleRes, config: titleConfig, x: 150);

    final ruleY = titleRes.lastLineCenterY + (titleRes.fontSize * 1.15 * 0.9) + 20;
    _drawRule(canvas, 150, ruleY, 30, 1.0, pal.foil, opacityPercent: 60);

    final authorConfig = TextPlacementConfig(
      width: 232,
      maxLines: 1,
      baseSize: 25,
      minSize: 22,
      lineHeight: 1.0,
      letterSpacing: 1.6,
      uppercase: true,
      centerY: ruleY + 30,
      style: _cinzel(fontWeight: coverAuthorWeight),
      color: pal.foil,
    );
    final authorRes = CoverTextEngine.fitText(rawText: author, config: authorConfig);
    CoverTextEngine.drawFittedText(canvas, result: authorRes, config: authorConfig, x: 150);
  }
}

/// Template 4 — Debossed Heritage Panel: sunken blind-debossed inner field
/// with a foil header diamond ornament on herringbone twill.
abstract final class DebossedHeritageCover {
  static void draw(Canvas canvas, CoverRandom rand, String title, String author, bool isDark) {
    final pal = rand.pick(isDark ? _bookPalettesDark : _bookPalettesLight);
    final shadowColor = isDark ? const Color(0xFF120D0A) : const Color(0xFF140D0A);

    _fillBackground(canvas, pal.cloth);
    CoverTextures.drawHerringboneTwill(canvas, pal.texture);

    // Sunken inner field: shadow fill, blind-deboss border, foil border.
    canvas.drawRRect(
      RRect.fromRectAndRadius(const .fromLTWH(18, 18, 264, 414), const .circular(3)),
      Paint()..color = shadowColor.alphaPercent(28),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(const .fromLTWH(18, 18, 264, 414), const .circular(3)),
      _stroke(shadowColor, 2.4, opacityPercent: 55),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(const .fromLTWH(23, 23, 254, 404), const .circular(2)),
      _stroke(pal.foil, 1.2, opacityPercent: 85),
    );

    // Header diamond ornament: horizontal line + rotated diamond + dot.
    canvas.drawLine(
      const Offset(114, 84),
      const Offset(186, 84),
      _stroke(pal.foil, 1.2, opacityPercent: 85),
    );
    canvas.drawPath(
      Path()
        ..moveTo(150, 75)
        ..lineTo(159, 84)
        ..lineTo(150, 93)
        ..lineTo(141, 84)
        ..close(),
      Paint()..color = pal.foil,
    );
    canvas.drawCircle(const Offset(150, 84), 1.5, Paint()..color = pal.cloth);

    final titleConfig = TextPlacementConfig(
      width: 234,
      maxLines: 4,
      baseSize: 36,
      minSize: 28,
      lineHeight: 1.15,
      letterSpacing: 1.2,
      uppercase: true,
      centerY: 212,
      style: _cinzel(fontWeight: coverTitleWeight),
      color: pal.foil,
    );
    final titleRes = CoverTextEngine.fitText(rawText: title, config: titleConfig);
    CoverTextEngine.drawFittedText(canvas, result: titleRes, config: titleConfig, x: 150);

    final ruleY = titleRes.lastLineCenterY + (titleRes.fontSize * 1.15 * 0.9) + 22;
    _drawRule(canvas, 150, ruleY, 30, 1.2, pal.foil, opacityPercent: 70);

    final authorConfig = TextPlacementConfig(
      width: 224,
      maxLines: 1,
      baseSize: 25,
      minSize: 21,
      lineHeight: 1.0,
      letterSpacing: 1.6,
      uppercase: true,
      centerY: ruleY + 30,
      style: _cinzel(fontWeight: coverAuthorWeight),
      color: pal.foil,
    );
    final authorRes = CoverTextEngine.fitText(rawText: author, config: authorConfig);
    CoverTextEngine.drawFittedText(canvas, result: authorRes, config: authorConfig, x: 150);
  }
}

/// Template 5 — Celestial Starline: astrolabe celestial dome arcs with
/// radiant rays and constellation stars over moiré silk.
abstract final class CelestialStarlineCover {
  static void draw(Canvas canvas, CoverRandom rand, String title, String author, bool isDark) {
    final pal = rand.pick(isDark ? _bookPalettesDark : _bookPalettesLight);

    _fillBackground(canvas, pal.cloth);
    CoverTextures.drawMoireSilk(canvas, pal.texture);

    canvas.drawRect(const .fromLTWH(15, 15, 270, 420), _stroke(pal.foil, 1.3, opacityPercent: 88));

    // Celestial astrolabe dome, clipped to the upper hemisphere.
    const domeCenter = Offset(150, 138);
    canvas.save();
    canvas.clipRect(const .fromLTWH(0, 0, coverCanvasWidth, 139));

    const domeArcs = [(88.0, 1.5), (68.0, 0.9), (48.0, 0.9), (28.0, 0.9)];
    for (final (radius, strokeWidth) in domeArcs) {
      canvas.drawCircle(domeCenter, radius, _stroke(pal.foil, strokeWidth));
    }

    // Five radiant rays at -60°..60° from vertical.
    for (final degrees in const [-60.0, -30.0, 0.0, 30.0, 60.0]) {
      final angle = degrees * math.pi / 180;
      final dx = math.sin(angle);
      final dy = -math.cos(angle);
      canvas.drawLine(
        Offset(domeCenter.dx + 14 * dx, domeCenter.dy + 14 * dy),
        Offset(domeCenter.dx + 86 * dx, domeCenter.dy + 86 * dy),
        _stroke(pal.foil, 1.0, opacityPercent: 80),
      );
    }

    // Constellation stars.
    canvas.drawCircle(const Offset(150, 80), 2.5, Paint()..color = pal.foil);
    canvas.drawCircle(const Offset(114, 96), 1.5, Paint()..color = pal.foil);
    canvas.drawCircle(const Offset(186, 96), 1.5, Paint()..color = pal.foil);

    canvas.restore();

    // Horizon line below the dome.
    canvas.drawLine(
      const Offset(36, 148),
      const Offset(264, 148),
      _stroke(pal.foil, 1.2, opacityPercent: 75),
    );

    final titleConfig = TextPlacementConfig(
      width: 236,
      maxLines: 4,
      baseSize: 36,
      minSize: 28,
      lineHeight: 1.15,
      letterSpacing: 1.2,
      uppercase: true,
      centerY: 245,
      style: _cinzel(fontWeight: coverTitleWeight),
      color: pal.foil,
    );
    final titleRes = CoverTextEngine.fitText(rawText: title, config: titleConfig);
    CoverTextEngine.drawFittedText(canvas, result: titleRes, config: titleConfig, x: 150);

    final ruleY = titleRes.lastLineCenterY + (titleRes.fontSize * 1.15 * 0.9) + 20;
    _drawRule(canvas, 150, ruleY, 30, 1.2, pal.foil, opacityPercent: 70);

    final authorConfig = TextPlacementConfig(
      width: 226,
      maxLines: 1,
      baseSize: 25,
      minSize: 22,
      lineHeight: 1.0,
      letterSpacing: 1.6,
      uppercase: true,
      centerY: ruleY + 30,
      style: _cinzel(fontWeight: coverAuthorWeight),
      color: pal.foil,
    );
    final authorRes = CoverTextEngine.fitText(rawText: author, config: authorConfig);
    CoverTextEngine.drawFittedText(canvas, result: authorRes, config: authorConfig, x: 150);
  }
}
