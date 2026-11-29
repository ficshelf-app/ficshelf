import 'dart:math' as math;
import 'dart:ui' as ui show Picture;

import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/widgets/domain/cover_engine.dart';
import 'package:ficshelf/core/widgets/domain/cover_layout.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

/// Virtual cover canvas every template paints into. Real widgets scale-blit
/// this onto their actual size.
const double coverCanvasWidth = 300;
const double coverCanvasHeight = 450;

const Rect _coverRect = .fromLTWH(0, 0, coverCanvasWidth, coverCanvasHeight);

/// Picks and paints one of the six Modern Fine Press cover templates for
/// [title]/[author].
void drawCoverTemplate(
  Canvas canvas,
  CoverRandom rand,
  String title,
  String author,
  bool isDark, {
  @visibleForTesting int? templateIndex,
}) {
  switch (templateIndex ?? rand.nextInt(6)) {
    case 0:
      ClassicFramedCover.draw(canvas, rand, title, author, isDark);
    case 1:
      QuarterBoundCover.draw(canvas, rand, title, author, isDark);
    case 2:
      FolioMedallionCover.draw(canvas, rand, title, author, isDark);
    case 3:
      ArchBookplateCover.draw(canvas, rand, title, author, isDark);
    case 4:
      BookclothPlaqueCover.draw(canvas, rand, title, author, isDark);
    case 5:
      BandedMeridianCover.draw(canvas, rand, title, author, isDark);
  }
}

typedef _PressPalette = ({
  Color cloth,
  Color texture,
  Color foil,
  Color spine,
  Color paper,
  Color paperInk,
  Color paperBorder,
});

const _palettesLight = <_PressPalette>[
  (
    cloth: Color(0xFF112A4C),
    texture: Color(0xFF0A1B33),
    foil: Color(0xFFE7D192),
    spine: Color(0xFF421D26),
    paper: Color(0xFFF1EAE0),
    paperInk: Color(0xFF112540),
    paperBorder: Color(0xFFE7D192),
  ),
  (
    cloth: Color(0xFF2A425E),
    texture: Color(0xFF1D2F45),
    foil: Color(0xFFEAEFF6),
    spine: Color(0xFF162334),
    paper: Color(0xFFF0ECE4),
    paperInk: Color(0xFF1C2D42),
    paperBorder: Color(0xFFD5DCE6),
  ),
  (
    cloth: Color(0xFF5A1E2D),
    texture: Color(0xFF3E121D),
    foil: Color(0xFFEBD08A),
    spine: Color(0xFF261419),
    paper: Color(0xFFF2EAE1),
    paperInk: Color(0xFF3D131E),
    paperBorder: Color(0xFFEBD08A),
  ),
  (
    cloth: Color(0xFF1D4336),
    texture: Color(0xFF122C23),
    foil: Color(0xFFE6CC8C),
    spine: Color(0xFF3D241B),
    paper: Color(0xFFEFEAE0),
    paperInk: Color(0xFF143027),
    paperBorder: Color(0xFFE6CC8C),
  ),
  (
    cloth: Color(0xFF42294A),
    texture: Color(0xFF2C1932),
    foil: Color(0xFFEAC7B8),
    spine: Color(0xFF211426),
    paper: Color(0xFFF2EBEB),
    paperInk: Color(0xFF2F1C36),
    paperBorder: Color(0xFFEAC7B8),
  ),
  (
    cloth: Color(0xFF3B2821),
    texture: Color(0xFF261813),
    foil: Color(0xFFE6BD7E),
    spine: Color(0xFF1B1310),
    paper: Color(0xFFF2EAE0),
    paperInk: Color(0xFF2E1E18),
    paperBorder: Color(0xFFE6BD7E),
  ),
  (
    cloth: Color(0xFF7B3D2B),
    texture: Color(0xFF59291B),
    foil: Color(0xFFF3E2BE),
    spine: Color(0xFF331B16),
    paper: Color(0xFFF3ECE0),
    paperInk: Color(0xFF4C2217),
    paperBorder: Color(0xFFF3E2BE),
  ),
  (
    cloth: Color(0xFF222730),
    texture: Color(0xFF161920),
    foil: Color(0xFFDCE3EE),
    spine: Color(0xFF4A1F29),
    paper: Color(0xFFEDEAE3),
    paperInk: Color(0xFF1B2028),
    paperBorder: Color(0xFFDCE3EE),
  ),
  (
    cloth: Color(0xFFDDE3EB),
    texture: Color(0xFFC7D0DC),
    foil: Color(0xFF142A4C),
    spine: Color(0xFF1B355C),
    paper: Color(0xFFF4EFE6),
    paperInk: Color(0xFF142A4C),
    paperBorder: Color(0xFF2D4870),
  ),
];

const _palettesDark = <_PressPalette>[
  (
    cloth: Color(0xFF0E223D),
    texture: Color(0xFF081426),
    foil: Color(0xFFE2CA88),
    spine: Color(0xFF36171E),
    paper: Color(0xFF202A3B),
    paperInk: Color(0xFFEDE5D6),
    paperBorder: Color(0xFFE2CA88),
  ),
  (
    cloth: Color(0xFF1E3045),
    texture: Color(0xFF142130),
    foil: Color(0xFFDDE4F0),
    spine: Color(0xFF121C2A),
    paper: Color(0xFF2B384A),
    paperInk: Color(0xFFEDF1F7),
    paperBorder: Color(0xFF9EB0C9),
  ),
  (
    cloth: Color(0xFF461622),
    texture: Color(0xFF2F0D16),
    foil: Color(0xFFE4C680),
    spine: Color(0xFF1F1115),
    paper: Color(0xFF2D2125),
    paperInk: Color(0xFFF0E6DA),
    paperBorder: Color(0xFFE4C680),
  ),
  (
    cloth: Color(0xFF16342A),
    texture: Color(0xFF0D211A),
    foil: Color(0xFFDFC484),
    spine: Color(0xFF311D16),
    paper: Color(0xFF222E2A),
    paperInk: Color(0xFFECE7DC),
    paperBorder: Color(0xFFDFC484),
  ),
  (
    cloth: Color(0xFF321E39),
    texture: Color(0xFF201225),
    foil: Color(0xFFE3C0B2),
    spine: Color(0xFF1A101E),
    paper: Color(0xFF2B2430),
    paperInk: Color(0xFFEFE8EC),
    paperBorder: Color(0xFFE3C0B2),
  ),
  (
    cloth: Color(0xFF2E1E18),
    texture: Color(0xFF1C120E),
    foil: Color(0xFFDFB578),
    spine: Color(0xFF17100D),
    paper: Color(0xFF2B2523),
    paperInk: Color(0xFFEFE7DB),
    paperBorder: Color(0xFFDFB578),
  ),
  (
    cloth: Color(0xFF5E2D1F),
    texture: Color(0xFF421D13),
    foil: Color(0xFFEAD7B0),
    spine: Color(0xFF291511),
    paper: Color(0xFF302420),
    paperInk: Color(0xFFF2EADC),
    paperBorder: Color(0xFFEAD7B0),
  ),
  (
    cloth: Color(0xFF161920),
    texture: Color(0xFF0E1015),
    foil: Color(0xFFD2DAE8),
    spine: Color(0xFF3E1922),
    paper: Color(0xFF292E38),
    paperInk: Color(0xFFEBEFF5),
    paperBorder: Color(0xFF9BA7BC),
  ),
  (
    cloth: Color(0xFF253143),
    texture: Color(0xFF18202D),
    foil: Color(0xFFDCE3F0),
    spine: Color(0xFF131A24),
    paper: Color(0xFF1A222F),
    paperInk: Color(0xFFE7ECF4),
    paperBorder: Color(0xFF9EB0C9),
  ),
];

/// Scale-aware vector binding textures recorded once inside [ui.Picture].
abstract final class CoverTextures {
  static final Path _linenWeavePath = () {
    final path = Path();
    for (double x = -450; x < coverCanvasWidth + 450; x += 18) {
      path
        ..moveTo(x, 0)
        ..lineTo(x + 450, coverCanvasHeight)
        ..moveTo(x + 450, 0)
        ..lineTo(x, coverCanvasHeight);
    }
    return path;
  }();

  static final Path _laidRibPath = () {
    final path = Path();
    for (double y = 0; y < coverCanvasHeight; y += 10) {
      path
        ..moveTo(0, y)
        ..lineTo(coverCanvasWidth, y);
    }
    return path;
  }();

  static final Path _laidChainPath = () {
    final path = Path();
    for (double x = 20; x < coverCanvasWidth; x += 32) {
      path
        ..moveTo(x, 0)
        ..lineTo(x, coverCanvasHeight);
    }
    return path;
  }();

  static final Path _diamondBuckramPath = () {
    final path = Path();
    for (double y = 0; y < coverCanvasHeight; y += 18) {
      for (double x = 0; x < coverCanvasWidth; x += 18) {
        path
          ..moveTo(x + 9, y)
          ..lineTo(x + 18, y + 9)
          ..lineTo(x + 9, y + 18)
          ..lineTo(x, y + 9)
          ..close();
      }
    }
    return path;
  }();

  static final Path _herringboneTwillPath = () {
    final path = Path();
    for (double y = 0; y < coverCanvasHeight; y += 16) {
      for (double x = 0; x < coverCanvasWidth; x += 16) {
        path
          ..moveTo(x, y)
          ..lineTo(x + 8, y + 8)
          ..lineTo(x + 16, y)
          ..moveTo(x, y + 16)
          ..lineTo(x + 8, y + 8)
          ..lineTo(x + 16, y + 16);
      }
    }
    return path;
  }();

  static void drawLinenWeave(Canvas canvas, Color color) {
    canvas.drawPath(_linenWeavePath, _stroke(color, 1.2, opacityPercent: 36));
  }

  static void drawLaidRib(Canvas canvas, Color color) {
    canvas
      ..drawPath(_laidRibPath, _stroke(color, 1.1, opacityPercent: 32))
      ..drawPath(_laidChainPath, _stroke(color, 0.8, opacityPercent: 18));
  }

  static void drawDiamondBuckram(Canvas canvas, Color color) {
    canvas.drawPath(_diamondBuckramPath, _stroke(color, 1.1, opacityPercent: 34));
  }

  static void drawHerringboneTwill(Canvas canvas, Color color) {
    canvas.drawPath(_herringboneTwillPath, _stroke(color, 1.2, opacityPercent: 34));
  }
}

void _fillBackground(Canvas canvas, Color color) {
  canvas.drawRect(_coverRect, Paint()..color = color);
}

void _drawOuterRim(Canvas canvas, bool isDark) {
  final rimColor = isDark
      ? const Color(0xFFFFFFFF).alphaPercent(10)
      : const Color(0xFF000000).alphaPercent(9);
  canvas.drawRect(
    const .fromLTWH(0.75, 0.75, coverCanvasWidth - 1.5, coverCanvasHeight - 1.5),
    _stroke(rimColor, 1.5),
  );
}

const String _coverFontFamily = 'EBGaramond';

String _initial(String text) =>
    text.trim().isNotEmpty ? text.trim().substring(0, 1).toUpperCase() : '?';

Paint _stroke(Color color, double strokeWidth, {double opacityPercent = 100}) => Paint()
  ..color = color.alphaPercent(opacityPercent)
  ..style = .stroke
  ..strokeWidth = strokeWidth;

void _drawSwelledRule(Canvas canvas, Rect rect, Color color) {
  final cx = rect.center.dx;
  final cy = rect.center.dy;
  final hw = rect.width / 2;
  const hh = 1.1;
  final path = Path()
    ..moveTo(cx - hw, cy)
    ..quadraticBezierTo(cx - hw * 0.45, cy - hh, cx, cy - hh * 1.3)
    ..quadraticBezierTo(cx + hw * 0.45, cy - hh, cx + hw, cy)
    ..quadraticBezierTo(cx + hw * 0.45, cy + hh, cx, cy + hh * 1.3)
    ..quadraticBezierTo(cx - hw * 0.45, cy + hh, cx - hw, cy)
    ..close();
  canvas.drawPath(path, Paint()..color = color.alphaPercent(78));

  const d = 3.4;
  final diamond = Path()
    ..moveTo(cx, cy - d)
    ..lineTo(cx + d * 0.75, cy)
    ..lineTo(cx, cy + d)
    ..lineTo(cx - d * 0.75, cy)
    ..close();
  canvas.drawPath(diamond, Paint()..color = color.alphaPercent(90));
}

void _drawDiamondMark(Canvas canvas, Offset c, double r, Color color) {
  final path = Path()
    ..moveTo(c.dx, c.dy - r)
    ..lineTo(c.dx + r * 0.75, c.dy)
    ..lineTo(c.dx, c.dy + r)
    ..lineTo(c.dx - r * 0.75, c.dy)
    ..close();
  canvas.drawPath(path, Paint()..color = color);
}

TextPlacementConfig _garamondTitle(
  Color color,
  double width, {
  double baseSize = 44,
  double minSize = 34,
  int maxLines = 4,
}) => TextPlacementConfig(
  width: width,
  maxLines: maxLines,
  baseSize: baseSize,
  minSize: minSize,
  lineHeight: 1.08,
  centerY: 0,
  style: const TextStyle(fontFamily: _coverFontFamily, fontWeight: .w600),
  color: color,
);

TextPlacementConfig _garamondAuthor(
  Color color,
  double width, {
  double baseSize = 31,
  double minSize = 27,
  int maxLines = 2,
}) => TextPlacementConfig(
  width: width,
  maxLines: maxLines,
  baseSize: baseSize,
  minSize: minSize,
  lineHeight: 1.08,
  letterSpacing: 0.1,
  centerY: 0,
  style: const TextStyle(fontFamily: _coverFontFamily, fontWeight: .w400),
  color: color,
);

bool _isShortTitle(String title) {
  final trimmed = title.trim();
  return trimmed.split(RegExp(r'\s+')).length <= 2 && trimmed.length <= 14;
}

StackRule _swelledStackRule(Color color, {double widthFactor = 0.44, double minWidth = 34}) =>
    StackRule(
      height: 8,
      widthFactor: widthFactor,
      minWidth: minWidth,
      paint: (canvas, rect) => _drawSwelledRule(canvas, rect, color),
    );

void _drawCrest(Canvas canvas, int variant, Offset c, Color foil) {
  final strokePaint = _stroke(foil, 2.2)..strokeCap = .round;
  final fillPaint = Paint()..color = foil.alphaPercent(94);

  switch (variant % 4) {
    case 0: // Faceted compass rose
      for (var i = 0; i < 4; i++) {
        final a = i * math.pi / 2;
        final tip = Offset(c.dx + 19 * math.sin(a), c.dy - 19 * math.cos(a));
        final l = Offset(
          c.dx + 4.5 * math.sin(a - math.pi / 4),
          c.dy - 4.5 * math.cos(a - math.pi / 4),
        );
        final r = Offset(
          c.dx + 4.5 * math.sin(a + math.pi / 4),
          c.dy - 4.5 * math.cos(a + math.pi / 4),
        );
        final rightHalf = Path()
          ..moveTo(c.dx, c.dy)
          ..lineTo(tip.dx, tip.dy)
          ..lineTo(r.dx, r.dy)
          ..close();
        final leftHalf = Path()
          ..moveTo(c.dx, c.dy)
          ..lineTo(tip.dx, tip.dy)
          ..lineTo(l.dx, l.dy)
          ..close();
        canvas
          ..drawPath(rightHalf, fillPaint)
          ..drawPath(leftHalf, _stroke(foil, 1.5));
      }
      for (var i = 0; i < 4; i++) {
        final a = i * math.pi / 2 + math.pi / 4;
        canvas.drawLine(
          c,
          Offset(c.dx + 11 * math.sin(a), c.dy - 11 * math.cos(a)),
          _stroke(foil, 1.6),
        );
      }
      canvas.drawCircle(c, 3.0, fillPaint);

    case 1: // Armillary sphere
      canvas
        ..drawCircle(c, 15, strokePaint)
        ..save()
        ..translate(c.dx, c.dy)
        ..rotate(-math.pi / 6)
        ..drawOval(Rect.fromCenter(center: .zero, width: 32, height: 11), _stroke(foil, 1.8))
        ..restore()
        ..drawLine(Offset(c.dx - 20, c.dy), Offset(c.dx + 20, c.dy), _stroke(foil, 1.7))
        ..drawLine(Offset(c.dx, c.dy - 20), Offset(c.dx, c.dy + 20), _stroke(foil, 1.7))
        ..drawCircle(c, 3.2, fillPaint);

    case 2: // Classical laurel wreath
      final stemL = Path()
        ..moveTo(c.dx - 3, c.dy + 16)
        ..quadraticBezierTo(c.dx - 20, c.dy + 4, c.dx - 13, c.dy - 14);
      final stemR = Path()
        ..moveTo(c.dx + 3, c.dy + 16)
        ..quadraticBezierTo(c.dx + 20, c.dy + 4, c.dx + 13, c.dy - 14);
      canvas
        ..drawPath(stemL, strokePaint)
        ..drawPath(stemR, strokePaint);
      for (final (dx, dy, ang) in const [
        (-11.0, -9.0, -0.6),
        (-16.0, 0.0, -1.0),
        (-13.0, 9.0, -1.4),
        (11.0, -9.0, 0.6),
        (16.0, 0.0, 1.0),
        (13.0, 9.0, 1.4),
      ]) {
        canvas
          ..save()
          ..translate(c.dx + dx, c.dy + dy)
          ..rotate(ang);
        final leaf = Path()
          ..moveTo(0, -5)
          ..quadraticBezierTo(4.2, 0, 0, 5)
          ..quadraticBezierTo(-4.2, 0, 0, -5)
          ..close();
        canvas
          ..drawPath(leaf, fillPaint)
          ..restore();
      }
      _drawDiamondMark(canvas, Offset(c.dx, c.dy - 16), 3.6, foil);

    default: // Octagram printer's mark
      canvas
        ..drawRect(Rect.fromCenter(center: c, width: 22, height: 22), strokePaint)
        ..save()
        ..translate(c.dx, c.dy)
        ..rotate(math.pi / 4)
        ..drawRect(Rect.fromCenter(center: .zero, width: 22, height: 22), strokePaint)
        ..restore()
        ..drawCircle(c, 4.2, fillPaint);
  }
}

/// Template 0 — Classic Framed: linen crossweave, double foil frame, and a
/// crisp geometric press emblem above mixed-case EB Garamond typography.
abstract final class ClassicFramedCover {
  static void draw(Canvas canvas, CoverRandom rand, String title, String author, bool isDark) {
    final pal = rand.pick(isDark ? _palettesDark : _palettesLight);
    final emblem = rand.nextInt(4);

    _fillBackground(canvas, pal.cloth);
    CoverTextures.drawLinenWeave(canvas, pal.texture);

    canvas
      ..drawRect(const .fromLTWH(16, 16, 268, 418), _stroke(pal.foil, 2.8, opacityPercent: 92))
      ..drawRect(const .fromLTWH(23, 23, 254, 404), _stroke(pal.foil, 1.0, opacityPercent: 45));

    _drawCrest(canvas, emblem, const Offset(150, 72), pal.foil);
    _drawSwelledRule(canvas, const .fromLTWH(130, 102, 40, 8), pal.foil);

    CoverStack.draw(
      canvas,
      zone: const .fromLTRB(34, 124, 266, 408),
      items: [
        StackText(
          title,
          _garamondTitle(pal.foil, 228, baseSize: _isShortTitle(title) ? 52 : 44),
          role: .title,
        ),
        const StackGap(0.55),
        _swelledStackRule(pal.foil, widthFactor: 0.45, minWidth: 36),
        const StackGap(0.45),
        StackText(author, _garamondAuthor(pal.foil.alphaPercent(94), 228), role: .author),
      ],
    );
    _drawOuterRim(canvas, isDark);
  }
}

/// Template 1 — Quarter-Bound: contrasting leather spine with raised foil
/// hubs and matching corner tips over herringbone twill.
abstract final class QuarterBoundCover {
  static void draw(Canvas canvas, CoverRandom rand, String title, String author, bool isDark) {
    final pal = rand.pick(isDark ? _palettesDark : _palettesLight);

    _fillBackground(canvas, pal.cloth);
    CoverTextures.drawHerringboneTwill(canvas, pal.texture);

    canvas.drawRect(const .fromLTWH(0, 0, 44, coverCanvasHeight), Paint()..color = pal.spine);
    for (final y in const [58.0, 126.0, 225.0, 324.0, 392.0]) {
      canvas
        ..drawLine(Offset(5, y), Offset(37, y), _stroke(pal.foil, 2.2, opacityPercent: 85))
        ..drawLine(Offset(5, y + 4), Offset(37, y + 4), _stroke(pal.foil, 1.0, opacityPercent: 45));
    }

    canvas
      ..drawLine(
        const Offset(40, 0),
        const Offset(40, coverCanvasHeight),
        _stroke(const Color(0xFF0A0808), 1.8, opacityPercent: 55),
      )
      ..drawLine(
        const Offset(44, 0),
        const Offset(44, coverCanvasHeight),
        _stroke(pal.foil, 2.8, opacityPercent: 90),
      );

    final cornerTopRight = Path()
      ..moveTo(256, 0)
      ..lineTo(300, 0)
      ..lineTo(300, 44)
      ..close();
    final cornerBottomRight = Path()
      ..moveTo(256, 450)
      ..lineTo(300, 450)
      ..lineTo(300, 406)
      ..close();
    canvas
      ..drawPath(cornerTopRight, Paint()..color = pal.spine)
      ..drawPath(cornerBottomRight, Paint()..color = pal.spine)
      ..drawLine(
        const Offset(256, 0),
        const Offset(300, 44),
        _stroke(pal.foil, 2.2, opacityPercent: 88),
      )
      ..drawLine(
        const Offset(256, 450),
        const Offset(300, 406),
        _stroke(pal.foil, 2.2, opacityPercent: 88),
      );

    _drawDiamondMark(canvas, const Offset(172, 70), 6.0, pal.foil.alphaPercent(90));
    canvas
      ..drawCircle(const Offset(157, 70), 2.0, Paint()..color = pal.foil.alphaPercent(70))
      ..drawCircle(const Offset(187, 70), 2.0, Paint()..color = pal.foil.alphaPercent(70));

    CoverStack.draw(
      canvas,
      zone: const .fromLTRB(56, 102, 288, 416),
      items: [
        StackText(
          title,
          _garamondTitle(pal.foil, 224, baseSize: _isShortTitle(title) ? 50 : 44),
          role: .title,
        ),
        const StackGap(0.55),
        _swelledStackRule(pal.foil, widthFactor: 0.45, minWidth: 36),
        const StackGap(0.45),
        StackText(author, _garamondAuthor(pal.foil.alphaPercent(94), 228), role: .author),
      ],
    );
    _drawOuterRim(canvas, isDark);
  }
}

/// Template 2 — Folio Medallion: solid duotone monogram seal (circle,
/// lozenge, or octagon) with knocked-out EB Garamond initial.
abstract final class FolioMedallionCover {
  static void draw(Canvas canvas, CoverRandom rand, String title, String author, bool isDark) {
    final pal = rand.pick(isDark ? _palettesDark : _palettesLight);
    final shape = rand.nextInt(3);

    _fillBackground(canvas, pal.cloth);
    CoverTextures.drawDiamondBuckram(canvas, pal.texture);

    canvas
      ..drawRect(const .fromLTWH(16, 16, 268, 418), _stroke(pal.foil, 2.4, opacityPercent: 85))
      ..drawRect(const .fromLTWH(22, 22, 256, 406), _stroke(pal.foil, 0.9, opacityPercent: 35));

    const center = Offset(150, 102);
    const r = 46.0;
    final fillPaint = Paint()..color = pal.foil;
    final haloPaint = _stroke(pal.foil, 1.3, opacityPercent: 55);

    switch (shape) {
      case 0:
        canvas
          ..drawCircle(center, r, fillPaint)
          ..drawCircle(center, r + 5.5, haloPaint);
      case 1:
        Path lozenge(double radius) => Path()
          ..moveTo(center.dx, center.dy - radius)
          ..lineTo(center.dx + radius, center.dy)
          ..lineTo(center.dx, center.dy + radius)
          ..lineTo(center.dx - radius, center.dy)
          ..close();
        canvas
          ..drawPath(lozenge(r * 1.12), fillPaint)
          ..drawPath(lozenge((r + 6.5) * 1.12), haloPaint);
      default:
        Path octagon(double radius) {
          final path = Path();
          for (var i = 0; i < 8; i++) {
            final a = i * math.pi / 4 + math.pi / 8;
            final x = center.dx + radius * math.cos(a);
            final y = center.dy + radius * math.sin(a);
            if (i == 0) {
              path.moveTo(x, y);
            } else {
              path.lineTo(x, y);
            }
          }
          return path..close();
        }
        canvas
          ..drawPath(octagon(r * 1.04), fillPaint)
          ..drawPath(octagon((r + 6) * 1.04), haloPaint);
    }

    canvas
      ..drawLine(
        const Offset(42, 102),
        const Offset(82, 102),
        _stroke(pal.foil, 1.4, opacityPercent: 65),
      )
      ..drawLine(
        const Offset(218, 102),
        const Offset(258, 102),
        _stroke(pal.foil, 1.4, opacityPercent: 65),
      );

    final ch = _initial(title);
    final isWide = ch == 'W' || ch == 'M';
    final glyphSize = shape == 1 ? (isWide ? 44.0 : 50.0) : (isWide ? 50.0 : 58.0);
    final initialPainter = TextPainter(
      text: TextSpan(
        text: ch,
        style: TextStyle(
          fontFamily: _coverFontFamily,
          fontWeight: .w600,
          fontSize: glyphSize,
          height: 1.0,
          color: pal.cloth,
        ),
      ),
      textDirection: .ltr,
    )..layout();
    initialPainter.paint(
      canvas,
      Offset(center.dx - initialPainter.width / 2, center.dy - initialPainter.height / 2 - 2),
    );

    CoverStack.draw(
      canvas,
      zone: const .fromLTRB(34, 174, 266, 414),
      items: [
        StackText(
          title,
          _garamondTitle(pal.foil, 228, baseSize: _isShortTitle(title) ? 48 : 42),
          role: .title,
        ),
        const StackGap(0.5),
        _swelledStackRule(pal.foil, widthFactor: 0.42),
        const StackGap(0.45),
        StackText(author, _garamondAuthor(pal.foil.alphaPercent(94), 228), role: .author),
      ],
    );
    _drawOuterRim(canvas, isDark);
  }
}

/// Template 3 — Arch Bookplate: sculptural Roman arch archival inlay framed by
/// woven cloth.
abstract final class ArchBookplateCover {
  static void draw(Canvas canvas, CoverRandom rand, String title, String author, bool isDark) {
    final pal = rand.pick(isDark ? _palettesDark : _palettesLight);

    _fillBackground(canvas, pal.cloth);
    CoverTextures.drawLinenWeave(canvas, pal.texture);

    Path archPath(Rect r, double bottomRadius) {
      final radius = r.width / 2;
      return Path()
        ..moveTo(r.left, r.top + radius)
        ..arcTo(Rect.fromLTWH(r.left, r.top, r.width, r.width), math.pi, math.pi, false)
        ..lineTo(r.right, r.bottom - bottomRadius)
        ..quadraticBezierTo(r.right, r.bottom, r.right - bottomRadius, r.bottom)
        ..lineTo(r.left + bottomRadius, r.bottom)
        ..quadraticBezierTo(r.left, r.bottom, r.left, r.bottom - bottomRadius)
        ..close();
    }

    const outerRect = Rect.fromLTRB(22, 22, 278, 428);
    const innerRect = Rect.fromLTRB(29, 29, 271, 421);
    final outerArch = archPath(outerRect, 10);
    final innerArch = archPath(innerRect, 7);

    canvas
      ..drawPath(outerArch, Paint()..color = pal.paper)
      ..drawPath(outerArch, _stroke(pal.paperBorder, 2.6, opacityPercent: 90))
      ..drawPath(innerArch, _stroke(pal.paperInk, 1.1, opacityPercent: 35));

    _drawDiamondMark(canvas, const Offset(150, 66), 5.0, pal.paperInk.alphaPercent(72));

    final authorStack = CoverStack.draw(
      canvas,
      zone: const .fromLTRB(36, 326, 264, 410),
      anchor: .bottom,
      items: [
        StackText(author, _garamondAuthor(pal.paperInk.alphaPercent(90), 228), role: .author),
      ],
    );
    final authorTop = authorStack.rects.isEmpty ? 390.0 : authorStack.rects.first.top;

    CoverStack.draw(
      canvas,
      zone: .fromLTRB(38, 88, 262, authorTop - 14),
      items: [
        StackText(
          title,
          _garamondTitle(pal.paperInk, 220, baseSize: _isShortTitle(title) ? 48 : 42),
          role: .title,
        ),
        const StackGap(0.55),
        _swelledStackRule(pal.paperInk, widthFactor: 0.40, minWidth: 32),
      ],
    );
    _drawOuterRim(canvas, isDark);
  }
}

/// Template 4 — Bookcloth Plaque: laid-rib cloth framing a height-capped pasted
/// archival paper label.
abstract final class BookclothPlaqueCover {
  static void draw(Canvas canvas, CoverRandom rand, String title, String author, bool isDark) {
    final pal = rand.pick(isDark ? _palettesDark : _palettesLight);

    _fillBackground(canvas, pal.cloth);
    CoverTextures.drawLaidRib(canvas, pal.texture);

    canvas.drawRect(const .fromLTWH(14, 14, 272, 422), _stroke(pal.foil, 2.4, opacityPercent: 85));

    const plaqueWidth = 248.0;
    const innerWidth = 228.0;
    const maxInnerHeight = 264.0;

    final stackItems = [
      StackText(
        title,
        _garamondTitle(pal.paperInk, innerWidth, baseSize: _isShortTitle(title) ? 46 : 40),
        role: .title,
      ),
      const StackGap(0.5),
      _swelledStackRule(pal.paperInk, widthFactor: 0.42, minWidth: 32),
      const StackGap(0.45),
      StackText(
        author,
        _garamondAuthor(pal.paperInk.alphaPercent(90), innerWidth, baseSize: 30),
        role: .author,
      ),
    ];

    final measured = CoverStack.layout(
      zone: const .fromLTRB(36, 0, 36 + innerWidth, maxInnerHeight),
      items: stackItems,
      anchor: .top,
      recordDebug: false,
    );

    final contentH = measured.rects.isEmpty
        ? 100.0
        : measured.rects.last.bottom - measured.rects.first.top;
    final plaqueH = (contentH + 46.0).clamp(142.0, 314.0);
    final plaqueTop = (202.0 - plaqueH / 2).clamp(44.0, 126.0);
    final plaqueRect = Rect.fromLTWH((300 - plaqueWidth) / 2, plaqueTop, plaqueWidth, plaqueH);

    canvas
      ..drawRect(
        plaqueRect.shift(const Offset(0, 3)),
        Paint()..color = const Color(0xFF000000).alphaPercent(19),
      )
      ..drawRect(plaqueRect, Paint()..color = pal.paper)
      ..drawRect(plaqueRect, _stroke(pal.paperBorder, 2.2, opacityPercent: 90))
      ..drawRect(plaqueRect.deflate(6), _stroke(pal.paperInk, 1.0, opacityPercent: 40));

    CoverStack.draw(canvas, zone: plaqueRect.deflate(10), items: stackItems);

    final markY = ((plaqueRect.bottom + 434) / 2).clamp(376.0, 400.0);
    _drawDiamondMark(canvas, Offset(150, markY), 5.5, pal.foil.alphaPercent(85));
    _drawOuterRim(canvas, isDark);
  }
}

/// Template 5 — Banded Meridian: cloth top and bottom bands framing an archival
/// center field with a meridian observatory dome seated on the upper horizon.
abstract final class BandedMeridianCover {
  static void draw(Canvas canvas, CoverRandom rand, String title, String author, bool isDark) {
    final pal = rand.pick(isDark ? _palettesDark : _palettesLight);

    _fillBackground(canvas, pal.cloth);
    CoverTextures.drawDiamondBuckram(canvas, pal.texture);

    const bandTop = 104.0;
    const bandBottom = 346.0;

    canvas.drawRect(
      const .fromLTRB(0, bandTop, coverCanvasWidth, bandBottom),
      Paint()..color = pal.paper,
    );

    const domeCenter = Offset(150, bandTop);
    canvas
      ..save()
      ..clipRect(const .fromLTWH(0, 0, coverCanvasWidth, bandTop));
    for (final (r, w) in const [(64.0, 2.4), (44.0, 1.4), (24.0, 1.2)]) {
      canvas.drawCircle(domeCenter, r, _stroke(pal.foil, w, opacityPercent: 90));
    }
    for (final deg in const [-50.0, -25.0, 0.0, 25.0, 50.0]) {
      final rad = deg * math.pi / 180;
      canvas.drawLine(
        Offset(domeCenter.dx + 12 * math.sin(rad), domeCenter.dy - 12 * math.cos(rad)),
        Offset(domeCenter.dx + 64 * math.sin(rad), domeCenter.dy - 64 * math.cos(rad)),
        _stroke(pal.foil, 1.5, opacityPercent: 72),
      );
    }
    canvas
      ..restore()
      ..drawCircle(const Offset(150, bandTop - 44), 3.2, Paint()..color = pal.foil)
      ..drawLine(
        const Offset(0, bandTop),
        const Offset(coverCanvasWidth, bandTop),
        _stroke(pal.paperBorder, 2.8, opacityPercent: 94),
      )
      ..drawLine(
        const Offset(0, bandTop + 5),
        const Offset(coverCanvasWidth, bandTop + 5),
        _stroke(pal.paperInk, 1.0, opacityPercent: 35),
      )
      ..drawLine(
        const Offset(0, bandBottom),
        const Offset(coverCanvasWidth, bandBottom),
        _stroke(pal.paperBorder, 2.8, opacityPercent: 94),
      )
      ..drawLine(
        const Offset(0, bandBottom - 5),
        const Offset(coverCanvasWidth, bandBottom - 5),
        _stroke(pal.paperInk, 1.0, opacityPercent: 35),
      );

    CoverStack.draw(
      canvas,
      zone: const .fromLTRB(22, bandTop + 14, 278, bandBottom - 14),
      items: [
        StackText(
          title,
          _garamondTitle(pal.paperInk, 252, baseSize: _isShortTitle(title) ? 50 : 42),
          role: .title,
        ),
        const StackGap(0.55),
        _swelledStackRule(pal.paperInk, widthFactor: 0.42),
      ],
    );

    CoverStack.draw(
      canvas,
      zone: const .fromLTRB(22, bandBottom + 12, 278, 438),
      items: [StackText(author, _garamondAuthor(pal.foil, 252, baseSize: 32), role: .author)],
    );
    _drawOuterRim(canvas, isDark);
  }
}
