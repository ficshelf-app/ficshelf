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

typedef _CoverPainter = void Function(
  Canvas canvas,
  CoverRandom rand,
  String title,
  String author,
  bool isDark,
);

const _templates = <({int weight, _CoverPainter draw})>[
  (weight: 3, draw: ClassicFramedCover.draw),
  (weight: 3, draw: QuarterBoundCover.draw),
  (weight: 1, draw: FolioMedallionCover.draw),
  (weight: 1, draw: ArchBookplateCover.draw),
  (weight: 3, draw: BookclothPlaqueCover.draw),
  (weight: 3, draw: BandedMeridianCover.draw),
  (weight: 3, draw: FaberEditorialCover.draw),
  (weight: 3, draw: SteppedDecoCover.draw),
  (weight: 1, draw: DiptychWatermarkCover.draw),
  (weight: 3, draw: BookmarkRibbonCover.draw),
  (weight: 3, draw: OxfordCornerboundCover.draw),
];

@visibleForTesting
int get coverTemplateCount => _templates.length;

@visibleForTesting
final List<int> coverTemplateWeights = List.unmodifiable([for (final t in _templates) t.weight]);

@visibleForTesting
int pickCoverTemplateIndex(CoverRandom rand) => rand.pickWeightedIndex(coverTemplateWeights);

/// Picks and paints one of the weighted Modern Fine Press cover templates for
/// [title]/[author].
void drawCoverTemplate(
  Canvas canvas,
  CoverRandom rand,
  String title,
  String author,
  bool isDark, {
  @visibleForTesting int? templateIndex,
}) {
  final index = templateIndex ?? pickCoverTemplateIndex(rand);
  _templates[index].draw(canvas, rand, title, author, isDark);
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

const String _coverFontFamily = 'EBGaramond';
// EBGaramond OS/2 sCapHeight (650 / 1000 upm).
const double _garamondCapHeightRatio = 0.65;

void _drawCenteredInitial(
  Canvas canvas,
  String initial,
  Offset center,
  double fontSize,
  Color color,
) {
  final painter = TextPainter(
    text: TextSpan(
      text: initial,
      style: TextStyle(
        fontFamily: _coverFontFamily,
        fontWeight: .w600,
        fontSize: fontSize,
        height: 1.0,
        color: color,
      ),
    ),
    textDirection: .ltr,
  )..layout();
  final baseline = painter.computeDistanceToActualBaseline(.alphabetic);
  final capCenterY = baseline - (fontSize * _garamondCapHeightRatio) / 2;
  painter.paint(canvas, Offset(center.dx - painter.width / 2, center.dy - capCenterY));
}

String _initial(String text) {
  final trimmed = text.trim();
  if (trimmed.isEmpty) return '?';
  final match = RegExp(r'[\p{L}\p{N}]', unicode: true).firstMatch(trimmed);
  return (match?.group(0) ?? trimmed.substring(0, 1)).toUpperCase();
}

double _contrastRatio(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

Color _inkOnSpine(_PressPalette pal) =>
    _contrastRatio(pal.foil, pal.spine) >= 3.2 ? pal.foil : pal.paper;

Paint _stroke(Color color, double strokeWidth, {double opacityPercent = 100}) => Paint()
  ..color = color.alphaPercent(opacityPercent)
  ..style = .stroke
  ..strokeWidth = strokeWidth;

void _drawSwelledRule(Canvas canvas, Rect rect, Color color, {double opacityPercent = 78}) {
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
  canvas.drawPath(path, Paint()..color = color.alphaPercent(opacityPercent));
  _drawDiamondMark(canvas, rect.center, 3.4, color.alphaPercent(math.min(95, opacityPercent + 12)));
}

void _drawLeftTaperRule(Canvas canvas, Rect rect, Color color) {
  final y = rect.center.dy;
  final path = Path()
    ..moveTo(rect.left, y - 1.0)
    ..lineTo(rect.right - 4, y - 0.15)
    ..lineTo(rect.right, y)
    ..lineTo(rect.right - 4, y + 0.15)
    ..lineTo(rect.left, y + 1.0)
    ..close();
  canvas.drawPath(path, Paint()..color = color.alphaPercent(78));
  _drawDiamondMark(
    canvas,
    Offset(rect.left + math.min(20, rect.width * 0.28), y),
    2.8,
    color.alphaPercent(90),
  );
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

StackRule _leftStackRule(Color color, {double widthFactor = 0.42, double minWidth = 36}) =>
    StackRule(
      height: 8,
      widthFactor: widthFactor,
      minWidth: minWidth,
      paint: (canvas, rect) => _drawLeftTaperRule(canvas, rect, color),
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
    final isCompact = ch == 'W' || ch == 'M' || (shape == 1 && ch == 'Q');
    final glyphSize = shape == 1 ? (isCompact ? 44.0 : 50.0) : (isCompact ? 50.0 : 58.0);
    _drawCenteredInitial(canvas, ch, center, glyphSize, pal.cloth);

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
    const bandBottom = 380.0;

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
        const StackGap(0.45),
        StackText(
          author,
          _garamondAuthor(pal.paperInk.alphaPercent(90), 252, baseSize: 30),
          role: .author,
        ),
      ],
    );
    _drawDiamondMark(canvas, const Offset(150, 409), 5.5, pal.foil.alphaPercent(85));
  }
}

/// Template 6 — Faber Editorial: thin spine strip, top-right monogram seal,
/// and flush-left typography separated by a terminal diamond divider.
abstract final class FaberEditorialCover {
  static void draw(Canvas canvas, CoverRandom rand, String title, String author, bool isDark) {
    final pal = rand.pick(isDark ? _palettesDark : _palettesLight);

    _fillBackground(canvas, pal.cloth);
    CoverTextures.drawLaidRib(canvas, pal.texture);

    canvas
      ..drawRect(const .fromLTWH(0, 0, 14, coverCanvasHeight), Paint()..color = pal.spine)
      ..drawLine(
        const Offset(14, 0),
        const Offset(14, coverCanvasHeight),
        _stroke(pal.foil, 1.2, opacityPercent: 75),
      );

    const box = Rect.fromLTWH(244, 20, 26, 26);
    final spineInk = _inkOnSpine(pal);
    canvas
      ..drawLine(
        const Offset(32, 33),
        Offset(box.left, 33),
        _stroke(pal.foil, 1.0, opacityPercent: 72),
      )
      ..drawRect(box, Paint()..color = pal.spine)
      ..drawRect(box, _stroke(pal.foil, 1.25, opacityPercent: 92));

    _drawCenteredInitial(canvas, _initial(title), box.center, 16, spineInk);

    CoverStack.draw(
      canvas,
      zone: const .fromLTRB(32, 62, 270, 340),
      anchor: .top,
      align: .left,
      items: [
        StackText(
          title,
          _garamondTitle(pal.foil, 238, baseSize: _isShortTitle(title) ? 48 : 44, maxLines: 5),
          role: .title,
        ),
      ],
    );

    canvas.drawLine(
      const Offset(32, 358),
      const Offset(266, 358),
      _stroke(pal.foil, 1.05, opacityPercent: 78),
    );
    _drawDiamondMark(canvas, const Offset(266, 358), 3.4, pal.foil.alphaPercent(90));

    CoverStack.draw(
      canvas,
      zone: const .fromLTRB(32, 365, 270, 429),
      align: .left,
      items: [
        StackText(
          author,
          _garamondAuthor(pal.foil.alphaPercent(92), 238, baseSize: 28),
          role: .author,
        ),
      ],
    );

    canvas.drawLine(
      const Offset(32, 434),
      const Offset(268, 434),
      _stroke(pal.foil, 0.75, opacityPercent: 34),
    );
  }
}

/// Template 7 — Stepped Deco: rectilinear stepped inward double corners and a
/// nested geometric Art Deco header ornament over diamond buckram.
abstract final class SteppedDecoCover {
  static void draw(Canvas canvas, CoverRandom rand, String title, String author, bool isDark) {
    final pal = rand.pick(isDark ? _palettesDark : _palettesLight);

    _fillBackground(canvas, pal.cloth);
    CoverTextures.drawDiamondBuckram(canvas, pal.texture);

    Path steppedRect(double out, double step, double arm) {
      final l = out;
      final t = out;
      final r = coverCanvasWidth - out;
      final b = coverCanvasHeight - out;
      final li = out + step;
      final ti = out + step;
      final ri = r - step;
      final bi = b - step;
      return Path()
        ..moveTo(l + arm, t)
        ..lineTo(r - arm, t)
        ..lineTo(r - arm, ti)
        ..lineTo(ri, ti)
        ..lineTo(ri, t + arm)
        ..lineTo(r, t + arm)
        ..lineTo(r, b - arm)
        ..lineTo(ri, b - arm)
        ..lineTo(ri, bi)
        ..lineTo(r - arm, bi)
        ..lineTo(r - arm, b)
        ..lineTo(l + arm, b)
        ..lineTo(l + arm, bi)
        ..lineTo(li, bi)
        ..lineTo(li, b - arm)
        ..lineTo(l, b - arm)
        ..lineTo(l, t + arm)
        ..lineTo(li, t + arm)
        ..lineTo(li, ti)
        ..lineTo(l + arm, ti)
        ..close();
    }

    canvas
      ..drawPath(steppedRect(12, 8, 22), _stroke(pal.foil, 1.4, opacityPercent: 88))
      ..drawPath(steppedRect(17, 7, 17), _stroke(pal.foil, 0.8, opacityPercent: 48));

    const cx = 150.0;
    const cy = 62.0;
    canvas
      ..drawLine(
        const Offset(84, cy),
        const Offset(216, cy),
        _stroke(pal.foil, 0.85, opacityPercent: 72),
      )
      ..drawRect(
        .fromCenter(center: const Offset(cx, cy), width: 42, height: 14),
        Paint()..color = pal.cloth,
      )
      ..drawRect(
        .fromCenter(center: const Offset(cx, cy), width: 40, height: 14),
        _stroke(pal.foil, 1.15, opacityPercent: 88),
      )
      ..drawRect(
        .fromCenter(center: const Offset(cx, cy), width: 16, height: 22),
        Paint()..color = pal.cloth,
      )
      ..drawRect(
        .fromCenter(center: const Offset(cx, cy), width: 16, height: 22),
        _stroke(pal.foil, 1.15, opacityPercent: 92),
      );
    _drawDiamondMark(canvas, const Offset(cx, cy), 4.0, pal.foil);

    CoverStack.draw(
      canvas,
      zone: const .fromLTRB(28, 92, 272, 424),
      items: [
        StackText(
          title,
          _garamondTitle(pal.foil, 236, baseSize: _isShortTitle(title) ? 48 : 42, maxLines: 5),
          role: .title,
        ),
        const StackGap(0.55),
        _swelledStackRule(pal.foil, minWidth: 36),
        const StackGap(0.55),
        StackText(
          author,
          _garamondAuthor(pal.foil.alphaPercent(90), 238, baseSize: 28),
          role: .author,
        ),
      ],
    );
  }
}

/// Template 8 — Diptych Watermark: horizontal cloth/paper split with a giant
/// cropped EB Garamond initial watermark in the upper field and an anchored
/// cloth foot strip at the bottom.
abstract final class DiptychWatermarkCover {
  static void draw(Canvas canvas, CoverRandom rand, String title, String author, bool isDark) {
    final pal = rand.pick(isDark ? _palettesDark : _palettesLight);

    const splitY = 162.0;
    const footTop = 432.0;

    canvas
      ..save()
      ..clipRect(const .fromLTRB(0, 0, coverCanvasWidth, splitY))
      ..drawRect(const .fromLTRB(0, 0, coverCanvasWidth, splitY), Paint()..color = pal.cloth);
    CoverTextures.drawLinenWeave(canvas, pal.texture);

    final markColor = pal.cloth.computeLuminance() > 0.35
        ? pal.spine.alphaPercent(28)
        : pal.foil.alphaPercent(28);
    final wmPainter = TextPainter(
      text: TextSpan(
        text: _initial(title),
        style: TextStyle(
          fontFamily: _coverFontFamily,
          fontWeight: .w600,
          fontSize: 215,
          height: 1.0,
          color: markColor,
        ),
      ),
      textDirection: .ltr,
      textAlign: .center,
    )..layout();
    wmPainter.paint(
      canvas,
      Offset((coverCanvasWidth - wmPainter.width) / 2, splitY - wmPainter.height * 0.80),
    );

    canvas
      ..drawLine(
        const Offset(24, splitY - 12),
        const Offset(94, splitY - 12),
        _stroke(pal.foil, 0.9, opacityPercent: 52),
      )
      ..drawLine(
        const Offset(206, splitY - 12),
        const Offset(276, splitY - 12),
        _stroke(pal.foil, 0.9, opacityPercent: 52),
      )
      ..restore()
      ..drawRect(const .fromLTRB(0, splitY, coverCanvasWidth, footTop), Paint()..color = pal.paper)
      ..drawRect(
        const .fromLTRB(0, footTop, coverCanvasWidth, coverCanvasHeight),
        Paint()..color = pal.cloth,
      )
      ..drawLine(
        const Offset(0, splitY),
        const Offset(coverCanvasWidth, splitY),
        _stroke(pal.paperBorder, 2.2, opacityPercent: 92),
      )
      ..drawLine(
        const Offset(24, splitY + 5),
        const Offset(276, splitY + 5),
        _stroke(pal.paperInk, 0.7, opacityPercent: 35),
      )
      ..drawLine(
        const Offset(0, footTop),
        const Offset(coverCanvasWidth, footTop),
        _stroke(pal.paperBorder, 1.5, opacityPercent: 85),
      );

    CoverStack.draw(
      canvas,
      zone: const .fromLTRB(26, 174, 274, 424),
      items: [
        StackText(
          title,
          _garamondTitle(pal.paperInk, 244, baseSize: _isShortTitle(title) ? 44 : 40),
          role: .title,
        ),
        const StackGap(0.55),
        _swelledStackRule(pal.paperInk, widthFactor: 0.42),
        const StackGap(0.55),
        StackText(
          author,
          _garamondAuthor(pal.paperInk.alphaPercent(88), 236, baseSize: 28),
          role: .author,
        ),
      ],
    );
  }
}

/// Template 9 — Bookmark Ribbon: single hairline cloth frame with an asymmetric
/// top-right swallowtail bookmark tab and flush-left typography below.
abstract final class BookmarkRibbonCover {
  static void draw(Canvas canvas, CoverRandom rand, String title, String author, bool isDark) {
    final pal = rand.pick(isDark ? _palettesDark : _palettesLight);

    _fillBackground(canvas, pal.cloth);
    CoverTextures.drawDiamondBuckram(canvas, pal.texture);

    canvas.drawRect(
      const .fromLTWH(14, 14, coverCanvasWidth - 28, coverCanvasHeight - 28),
      _stroke(pal.foil, 1.1, opacityPercent: 72),
    );

    const rl = 224.0;
    const rr = 264.0;
    const rb = 110.0;
    const notch = 92.0;
    const rcx = (rl + rr) / 2;

    final shadow = Path()
      ..moveTo(rl - 2, 0)
      ..lineTo(rr + 2, 0)
      ..lineTo(rr + 2, rb + 3)
      ..lineTo(rcx, notch + 3)
      ..lineTo(rl - 2, rb + 3)
      ..close();
    final ribbon = Path()
      ..moveTo(rl, 0)
      ..lineTo(rr, 0)
      ..lineTo(rr, rb)
      ..lineTo(rcx, notch)
      ..lineTo(rl, rb)
      ..close();
    final ribbonInk = _inkOnSpine(pal);
    final inner = Path()
      ..moveTo(rl + 4.5, 0)
      ..lineTo(rl + 4.5, rb - 8)
      ..lineTo(rcx, notch - 5.5)
      ..lineTo(rr - 4.5, rb - 8)
      ..lineTo(rr - 4.5, 0);

    canvas
      ..drawPath(shadow, Paint()..color = const Color(0xFF000000).alphaPercent(20))
      ..drawPath(ribbon, Paint()..color = pal.spine)
      ..drawPath(inner, _stroke(ribbonInk, 1.05, opacityPercent: 90));
    _drawDiamondMark(canvas, const Offset(rcx, 55.5), 5.5, ribbonInk);

    CoverStack.draw(
      canvas,
      zone: const .fromLTRB(32, 124, 268, 422),
      align: .left,
      items: [
        StackText(
          title,
          _garamondTitle(pal.foil, 236, baseSize: _isShortTitle(title) ? 48 : 44, maxLines: 5),
          role: .title,
        ),
        const StackGap(0.55),
        _leftStackRule(pal.foil),
        const StackGap(0.55),
        StackText(
          author,
          _garamondAuthor(pal.foil.alphaPercent(90), 232, baseSize: 28),
          role: .author,
        ),
      ],
    );
  }
}

/// Template 10 — Oxford Cornerbound: full archival paper board framed by four
/// diagonal cloth/leather corner pockets with double foil tooling.
abstract final class OxfordCornerboundCover {
  static void draw(Canvas canvas, CoverRandom rand, String title, String author, bool isDark) {
    final pal = rand.pick(isDark ? _palettesDark : _palettesLight);

    _fillBackground(canvas, pal.paper);
    canvas.drawPath(CoverTextures._laidRibPath, _stroke(pal.paperInk, 0.75, opacityPercent: 10));

    final cornerFill = pal.cloth.computeLuminance() > 0.35 ? pal.spine : pal.cloth;
    final cornerTool = _contrastRatio(pal.foil, cornerFill) >= 3.2 ? pal.foil : pal.paper;

    const cLeg = 66.0;
    const fInset = 16.0;
    const chamf = 57.0;

    final octagon = Path()
      ..moveTo(chamf, fInset)
      ..lineTo(coverCanvasWidth - chamf, fInset)
      ..lineTo(coverCanvasWidth - fInset, chamf)
      ..lineTo(coverCanvasWidth - fInset, coverCanvasHeight - chamf)
      ..lineTo(coverCanvasWidth - chamf, coverCanvasHeight - fInset)
      ..lineTo(chamf, coverCanvasHeight - fInset)
      ..lineTo(fInset, coverCanvasHeight - chamf)
      ..lineTo(fInset, chamf)
      ..close();
    canvas.drawPath(octagon, _stroke(pal.paperInk, 1.15, opacityPercent: 60));

    void drawCorner(double ox, double oy, double sx, double sy) {
      final pocket = Path()
        ..moveTo(ox, oy)
        ..lineTo(ox + sx * cLeg, oy)
        ..lineTo(ox, oy + sy * cLeg)
        ..close();
      canvas
        ..drawPath(pocket, Paint()..color = cornerFill)
        ..drawLine(
          Offset(ox + sx * (cLeg - 7), oy),
          Offset(ox, oy + sy * (cLeg - 7)),
          _stroke(cornerTool, 1.45, opacityPercent: 92),
        )
        ..drawLine(
          Offset(ox + sx * (cLeg - 12), oy),
          Offset(ox, oy + sy * (cLeg - 12)),
          _stroke(cornerTool, 0.75, opacityPercent: 55),
        );
    }

    drawCorner(0, 0, 1, 1);
    drawCorner(coverCanvasWidth, 0, -1, 1);
    drawCorner(0, coverCanvasHeight, 1, -1);
    drawCorner(coverCanvasWidth, coverCanvasHeight, -1, -1);

    for (final y in const [44.0, coverCanvasHeight - 44.0]) {
      _drawSwelledRule(canvas, Rect.fromLTWH(124, y - 4, 52, 8), pal.paperInk, opacityPercent: 58);
    }

    CoverStack.draw(
      canvas,
      zone: const .fromLTRB(28, 68, 272, 382),
      items: [
        StackText(
          title,
          _garamondTitle(pal.paperInk, 236, baseSize: _isShortTitle(title) ? 48 : 44, maxLines: 5),
          role: .title,
        ),
        const StackGap(0.55),
        _swelledStackRule(pal.paperInk, minWidth: 36),
        const StackGap(0.55),
        StackText(
          author,
          _garamondAuthor(pal.paperInk.alphaPercent(90), 238, baseSize: 28),
          role: .author,
        ),
      ],
    );
  }
}
