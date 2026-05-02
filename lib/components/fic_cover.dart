import 'dart:typed_data';
import 'dart:ui' as ui;
import 'dart:math' as math;

import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:auto_size_text/auto_size_text.dart';
import 'package:ficshelf/database/database.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:widgetbook_annotation/widgetbook_annotation.dart' as widgetbook;
import 'package:ficshelf/models/fic_status.dart';
import 'package:ficshelf/models/read_status.dart';

Future<Uint8List?> renderFicCoverPng(
  BuildContext context,
  Fic fic, {
  double width = 360,
  double height = 540,
}) async {
  final overlay = Overlay.maybeOf(context);
  if (overlay == null) return null;

  final boundaryKey = GlobalKey();
  final entry = OverlayEntry(
    builder: (context) => Positioned(
      left: -width - 100,
      top: -height - 100,
      width: width,
      height: height,
      child: Material(
        type: .transparency,
        child: RepaintBoundary(
          key: boundaryKey,
          child: FicCover(
            fic: fic,
            width: width,
            height: height,
            titleFontSize: 64,
            authorFontSize: 42,
          ),
        ),
      ),
    ),
  );

  overlay.insert(entry);
  try {
    await WidgetsBinding.instance.endOfFrame;
    await WidgetsBinding.instance.endOfFrame;
    final boundary = boundaryKey.currentContext?.findRenderObject();
    if (boundary is! RenderRepaintBoundary) return null;

    final image = await boundary.toImage(pixelRatio: 1);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();

    return byteData?.buffer.asUint8List();
  } finally {
    entry.remove();
  }
}

class FicCover extends StatelessWidget {
  final Fic fic;
  final double width;
  final double height;
  final double titleFontSize;
  final double authorFontSize;

  const FicCover({
    super.key,
    required this.fic,
    this.width = 80,
    this.height = 120,
    this.titleFontSize = 10,
    this.authorFontSize = 8,
  });

  @override
  Widget build(BuildContext context) {
    final seed = _stableHash(
      [fic.title.trim(), fic.author.trim(), fic.source?.trim() ?? ''].join('|'),
    );
    final palettes = _buildCoverPalettes(context);
    final palette = palettes[seed % palettes.length];
    final motif = _CoverMotif.values[(seed ~/ 7) % _CoverMotif.values.length];
    final motifLayout = _motifLayouts[motif]!;
    final monogram = _buildMonogram(fic.title, fic.author);
    final statusIcon = _buildStatusIcon();
    final padding = math.max(8.0, width * .12);
    final topInset = math.max(8.0, height * .08);
    final emblemHeight = math.max(32.0, height * .34);
    final emblemWidth = math.max(24.0, width - (padding * 2));
    final statusSize = math.max(12.0, width * .16);
    final titleMaxLines = width >= 120 ? 3 : 4;
    final titleLineHeight = width < 100 ? 1.12 : 1.08;
    final monogramFontSize = math.max(14.0, math.min(emblemWidth, emblemHeight) * .42);
    final monogramFrameWidth = emblemWidth * .78;
    final monogramFrameHeight = emblemHeight * .54;

    return Card(
      elevation: 3,
      margin: .zero,
      shape: RoundedRectangleBorder(borderRadius: .circular(8)),
      clipBehavior: .antiAlias,
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: .topCenter,
            end: .bottomCenter,
            colors: [palette.backgroundTop, palette.backgroundBottom],
          ),
          borderRadius: .circular(8),
          border: Border.all(color: palette.accent.alphaPercent(18)),
          boxShadow: [
            BoxShadow(
              color: palette.shadow.alphaPercent(22),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: _BackdropPainter(palette: palette, seed: seed),
              ),
            ),
            Positioned(
              left: padding,
              right: padding,
              top: topInset,
              height: emblemHeight,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _EmblemPainter(
                        palette: palette,
                        motif: motif,
                        layout: motifLayout,
                        seed: seed,
                      ),
                    ),
                  ),
                  Align(
                    alignment: const Alignment(0, (_monogramVerticalCenter * 2) - 1),
                    child: SizedBox(
                      width: monogramFrameWidth,
                      height: monogramFrameHeight,
                      child: FittedBox(
                        fit: .scaleDown,
                        child: Text(
                          monogram,
                          textAlign: .center,
                          style: GoogleFonts.fredoka(
                            color: palette.text.alphaPercent(94),
                            fontSize: monogramFontSize,
                            fontWeight: .w700,
                            height: 1,
                            letterSpacing: width > 100 ? .8 : .35,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              top: math.max(4.0, topInset - 6),
              right: math.max(4.0, padding - 5),
              child: Container(
                width: statusSize,
                height: statusSize,
                alignment: .center,
                decoration: BoxDecoration(
                  shape: .circle,
                  color: palette.plate.alphaPercent(12),
                  border: Border.all(color: palette.accent.alphaPercent(24)),
                ),
                child: Icon(
                  statusIcon,
                  size: math.max(8.0, width * .09),
                  color: palette.accent.alphaPercent(88),
                ),
              ),
            ),
            Positioned(
              left: padding,
              right: padding,
              bottom: math.max(8.0, height * .09),
              child: Column(
                mainAxisSize: .min,
                children: [
                  Container(
                    width: math.max(20.0, width * .32),
                    height: math.max(1.2, height * .008),
                    decoration: BoxDecoration(
                      color: palette.accent.alphaPercent(70),
                      borderRadius: .circular(999),
                    ),
                  ).paddingOnly(top: 4, bottom: 6),
                  AutoSizeText(
                    fic.title,
                    textAlign: .center,
                    maxFontSize: titleFontSize,
                    minFontSize: _quantizeFontSize(titleFontSize * .58),
                    stepGranularity: .5,
                    wrapWords: false,
                    style: GoogleFonts.lexend(
                      color: palette.text,
                      fontWeight: .w700,
                      height: titleLineHeight,
                      letterSpacing: width < 100 ? -.15 : -.25,
                    ),
                    maxLines: titleMaxLines,
                    overflow: .ellipsis,
                  ),
                  if (fic.author.isNotEmpty)
                    AutoSizeText(
                      fic.author,
                      textAlign: .center,
                      maxFontSize: authorFontSize,
                      minFontSize: _quantizeFontSize(authorFontSize * .72),
                      stepGranularity: .5,
                      wrapWords: false,
                      style: GoogleFonts.manrope(
                        color: palette.text.alphaPercent(76),
                        fontWeight: .w500,
                        letterSpacing: width < 100 ? .15 : .25,
                        height: 1,
                      ),
                      maxLines: 1,
                      overflow: .ellipsis,
                    ).paddingOnly(top: 6),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  IconData _buildStatusIcon() {
    return switch (fic.status) {
      .complete => Icons.done_rounded,
      .ongoing => Icons.autorenew_rounded,
    };
  }
}

const _monogramVerticalCenter = .45;

class _BackdropPainter extends CustomPainter {
  final _CoverPalette palette;
  final int seed;

  const _BackdropPainter({required this.palette, required this.seed});

  @override
  void paint(Canvas canvas, Size size) {
    final glowPaint = Paint()
      ..shader =
          RadialGradient(
            colors: [palette.accent.alphaPercent(26), palette.accent.alphaPercent(0)],
          ).createShader(
            .fromCircle(
              center: Offset(size.width * .5, size.height * .18),
              radius: size.width * .46,
            ),
          );
    canvas.drawCircle(Offset(size.width * .5, size.height * .18), size.width * .46, glowPaint);

    final dotPaint = Paint()..style = .fill;
    for (int i = 0; i < 5; i++) {
      final dx = size.width * (.16 + (_fraction(seed, i) * .68));
      final dy = size.height * (.07 + (_fraction(seed, i + 17) * .3));
      final radius = math.max(1.4, size.shortestSide * (.012 + (_fraction(seed, i + 31) * .01)));
      dotPaint.color = (i.isEven ? palette.accent : palette.text).alphaPercent(24 + (i * 8));
      canvas.drawCircle(Offset(dx, dy), radius, dotPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _BackdropPainter oldDelegate) {
    return oldDelegate.palette != palette || oldDelegate.seed != seed;
  }
}

class _EmblemPainter extends CustomPainter {
  final _CoverPalette palette;
  final _CoverMotif motif;
  final _CoverMotifLayout layout;
  final int seed;

  const _EmblemPainter({
    required this.palette,
    required this.motif,
    required this.layout,
    required this.seed,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * layout.centerY);
    final radius = math.min(size.width, size.height) * (.28 * layout.radiusScale);
    final strokeWidth = math.max(1.3, size.shortestSide * .028);
    final accentStroke = Paint()
      ..style = .stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = .round
      ..color = palette.accent.alphaPercent(72);
    final softStroke = Paint()
      ..style = .stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = .round
      ..color = palette.secondary.alphaPercent(58);
    final fillPaint = Paint()
      ..style = .fill
      ..color = palette.plate.alphaPercent(14);

    canvas.drawCircle(center, radius * 1.08, fillPaint);
    canvas.drawCircle(center, radius * .78, Paint()..color = palette.text.alphaPercent(5));

    switch (motif) {
      case .orbit:
        canvas.drawCircle(center, radius, accentStroke);
        canvas.drawArc(
          .fromCircle(center: center, radius: radius * 1.22),
          math.pi * .16,
          math.pi * 1.08,
          false,
          softStroke,
        );
        canvas.drawCircle(
          Offset(center.dx + (radius * 1.08), center.dy - (radius * .18)),
          strokeWidth * 1.25,
          Paint()..color = palette.secondary,
        );
      case .frame:
        final rect = RRect.fromRectAndRadius(
          .fromCenter(center: center, width: radius * 2.16, height: radius * 1.68),
          .circular(radius * .24),
        );
        canvas.drawRRect(rect, softStroke);
        canvas.drawLine(
          Offset(rect.left, rect.bottom),
          Offset(rect.left + (radius * .28), rect.bottom + (radius * .28)),
          softStroke,
        );
        canvas.drawLine(
          Offset(rect.right, rect.bottom),
          Offset(rect.right - (radius * .28), rect.bottom + (radius * .28)),
          softStroke,
        );
      case .axis:
        canvas.drawCircle(center, radius * .98, accentStroke);
        canvas.drawLine(
          Offset(center.dx - radius, center.dy),
          Offset(center.dx + radius, center.dy),
          accentStroke,
        );
        canvas.drawLine(
          Offset(center.dx, center.dy - radius),
          Offset(center.dx, center.dy + radius),
          softStroke,
        );
        canvas.drawCircle(center, strokeWidth * 1.15, Paint()..color = palette.secondary);
      case .lens:
        _drawLens(canvas, center, radius, accentStroke, -.34);
        _drawLens(canvas, center, radius, softStroke, .1);
      case .hex:
        final path = Path();
        for (int i = 0; i < 6; i++) {
          final angle = (math.pi / 3 * i) - math.pi / 2;
          final point = Offset(
            center.dx + math.cos(angle) * radius,
            center.dy + math.sin(angle) * radius,
          );
          if (i == 0) {
            path.moveTo(point.dx, point.dy);
          } else {
            path.lineTo(point.dx, point.dy);
          }
        }
        path.close();
        canvas.drawPath(path, accentStroke);
      case .arch:
        final Rect archRect = .fromCenter(
          center: center.translate(0, radius * .1),
          width: radius * 1.95,
          height: radius * 1.6,
        );
        canvas.drawArc(archRect, math.pi, math.pi, false, accentStroke);
        canvas.drawCircle(
          center.translate(0, -radius * .22),
          strokeWidth * 1.2,
          Paint()..color = palette.secondary,
        );
        canvas.drawLine(
          Offset(center.dx, center.dy - radius * .05),
          Offset(center.dx, center.dy + radius * .7),
          softStroke,
        );
      case .diamond:
        final diamondPath = Path()
          ..moveTo(center.dx, center.dy - radius)
          ..lineTo(center.dx + radius, center.dy)
          ..lineTo(center.dx, center.dy + radius)
          ..lineTo(center.dx - radius, center.dy)
          ..close();
        canvas.drawPath(diamondPath, accentStroke);
        canvas.drawPath(
          Path()
            ..moveTo(center.dx, center.dy - (radius * .54))
            ..lineTo(center.dx + (radius * .54), center.dy)
            ..lineTo(center.dx, center.dy + (radius * .54))
            ..lineTo(center.dx - (radius * .54), center.dy)
            ..close(),
          softStroke,
        );
      case .burst:
        canvas.drawCircle(center, radius * .78, softStroke);
        for (int i = 0; i < 8; i++) {
          final angle = (math.pi * 2 / 8) * i;
          final inner = Offset(
            center.dx + math.cos(angle) * (radius * .96),
            center.dy + math.sin(angle) * (radius * .96),
          );
          final outer = Offset(
            center.dx + math.cos(angle) * (radius * 1.24),
            center.dy + math.sin(angle) * (radius * 1.24),
          );
          canvas.drawLine(inner, outer, accentStroke);
        }
      case .halo:
        canvas.drawArc(
          .fromCircle(center: center, radius: radius * 1.12),
          math.pi * .1,
          math.pi * .8,
          false,
          accentStroke,
        );
        canvas.drawArc(
          .fromCircle(center: center, radius: radius * .88),
          math.pi * 1.12,
          math.pi * .8,
          false,
          softStroke,
        );
        canvas.drawCircle(
          Offset(center.dx - (radius * .98), center.dy + (radius * .18)),
          strokeWidth,
          Paint()..color = palette.secondary,
        );
        canvas.drawCircle(
          Offset(center.dx + (radius * .98), center.dy - (radius * .18)),
          strokeWidth,
          Paint()..color = palette.accent,
        );
    }
  }

  void _drawLens(Canvas canvas, Offset center, double radius, Paint paint, double verticalShift) {
    final rect = Rect.fromCenter(
      center: center.translate(0, radius * verticalShift),
      width: radius * 1.9,
      height: radius * .82,
    );
    final path = Path()
      ..moveTo(rect.left, rect.center.dy)
      ..quadraticBezierTo(rect.center.dx, rect.top, rect.right, rect.center.dy)
      ..quadraticBezierTo(rect.center.dx, rect.bottom, rect.left, rect.center.dy);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _EmblemPainter oldDelegate) {
    return oldDelegate.palette != palette ||
        oldDelegate.motif != motif ||
        oldDelegate.layout != layout ||
        oldDelegate.seed != seed;
  }
}

enum _CoverMotif { orbit, frame, axis, lens, hex, arch, diamond, burst, halo }

class _CoverMotifLayout {
  final double centerY;
  final double radiusScale;

  const _CoverMotifLayout({required this.centerY, this.radiusScale = 1});
}

const _motifLayouts = {
  _CoverMotif.orbit: _CoverMotifLayout(centerY: .5),
  _CoverMotif.frame: _CoverMotifLayout(centerY: .48, radiusScale: .94),
  _CoverMotif.axis: _CoverMotifLayout(centerY: .5),
  _CoverMotif.lens: _CoverMotifLayout(centerY: .5, radiusScale: .97),
  _CoverMotif.hex: _CoverMotifLayout(centerY: .5),
  _CoverMotif.arch: _CoverMotifLayout(centerY: .425, radiusScale: .93),
  _CoverMotif.diamond: _CoverMotifLayout(centerY: .5),
  _CoverMotif.burst: _CoverMotifLayout(centerY: .5),
  _CoverMotif.halo: _CoverMotifLayout(centerY: .5),
};

class _CoverPalette {
  final Color backgroundTop;
  final Color backgroundBottom;
  final Color accent;
  final Color secondary;
  final Color text;
  final Color plate;
  final Color shadow;

  const _CoverPalette({
    required this.backgroundTop,
    required this.backgroundBottom,
    required this.accent,
    required this.secondary,
    required this.text,
    required this.plate,
    required this.shadow,
  });
}

const _coverPalettes = [
  _CoverPalette(
    backgroundTop: Color(0xFF274766),
    backgroundBottom: Color(0xFF101A2A),
    accent: Color(0xFFF6C177),
    secondary: Color(0xFF9FD3C7),
    text: Color(0xFFF8F4EE),
    plate: Color(0xFFF6C177),
    shadow: Color(0xFF0A1220),
  ),
  _CoverPalette(
    backgroundTop: Color(0xFF47315A),
    backgroundBottom: Color(0xFF1C1324),
    accent: Color(0xFFF2A6C7),
    secondary: Color(0xFFE8C07D),
    text: Color(0xFFFFF7FC),
    plate: Color(0xFFF2A6C7),
    shadow: Color(0xFF120C19),
  ),
  _CoverPalette(
    backgroundTop: Color(0xFF335449),
    backgroundBottom: Color(0xFF13201B),
    accent: Color(0xFFD8E57D),
    secondary: Color(0xFF9ADBC5),
    text: Color(0xFFF8FFF1),
    plate: Color(0xFFD8E57D),
    shadow: Color(0xFF0E1713),
  ),
  _CoverPalette(
    backgroundTop: Color(0xFF5B3B33),
    backgroundBottom: Color(0xFF231712),
    accent: Color(0xFFF4B27A),
    secondary: Color(0xFFF7D5A1),
    text: Color(0xFFFFF8EE),
    plate: Color(0xFFF4B27A),
    shadow: Color(0xFF170F0C),
  ),
  _CoverPalette(
    backgroundTop: Color(0xFF324260),
    backgroundBottom: Color(0xFF171D31),
    accent: Color(0xFFA9C4FF),
    secondary: Color(0xFFF6C177),
    text: Color(0xFFF9FBFD),
    plate: Color(0xFFA9C4FF),
    shadow: Color(0xFF0F1320),
  ),
  _CoverPalette(
    backgroundTop: Color(0xFF234B55),
    backgroundBottom: Color(0xFF102127),
    accent: Color(0xFF8FD1C6),
    secondary: Color(0xFFF2D6A2),
    text: Color(0xFFF6FFFF),
    plate: Color(0xFF8FD1C6),
    shadow: Color(0xFF0C171B),
  ),
  _CoverPalette(
    backgroundTop: Color(0xFF593744),
    backgroundBottom: Color(0xFF1E1118),
    accent: Color(0xFFFFB38A),
    secondary: Color(0xFFFFDFC7),
    text: Color(0xFFFFF8F2),
    plate: Color(0xFFFFB38A),
    shadow: Color(0xFF170C10),
  ),
  _CoverPalette(
    backgroundTop: Color(0xFF294E4A),
    backgroundBottom: Color(0xFF0F1D1B),
    accent: Color(0xFF7FE0D1),
    secondary: Color(0xFFE9F6B2),
    text: Color(0xFFF5FFFC),
    plate: Color(0xFF7FE0D1),
    shadow: Color(0xFF091210),
  ),
  _CoverPalette(
    backgroundTop: Color(0xFF5A4331),
    backgroundBottom: Color(0xFF221810),
    accent: Color(0xFFFFC775),
    secondary: Color(0xFFF7E6B8),
    text: Color(0xFFFFFAF1),
    plate: Color(0xFFFFC775),
    shadow: Color(0xFF181109),
  ),
  _CoverPalette(
    backgroundTop: Color(0xFF3B435F),
    backgroundBottom: Color(0xFF151926),
    accent: Color(0xFFC3CEFF),
    secondary: Color(0xFF8AE0FF),
    text: Color(0xFFF8FAFF),
    plate: Color(0xFFC3CEFF),
    shadow: Color(0xFF0D1017),
  ),
  _CoverPalette(
    backgroundTop: Color(0xFF4A3559),
    backgroundBottom: Color(0xFF1A1220),
    accent: Color(0xFFD8B4FF),
    secondary: Color(0xFFFFD8A8),
    text: Color(0xFFFCF7FF),
    plate: Color(0xFFD8B4FF),
    shadow: Color(0xFF120C16),
  ),
];

List<_CoverPalette> _buildCoverPalettes(BuildContext context) {
  final accent = MediaQuery.of(context).platformBrightness == .dark
      ? context.primaryContainer
      : context.primary;

  return [
    _CoverPalette(
      backgroundTop: Color.lerp(accent, Colors.black, .2)!,
      backgroundBottom: Color.lerp(accent, const Color(0xFF09111B), .72)!,
      accent: Color.lerp(accent, Colors.white, .4)!,
      secondary: Color.lerp(accent, const Color(0xFFFFD89A), .45)!,
      text: Color.lerp(Colors.white, const Color(0xFFF7F4EF), .4)!,
      plate: Color.lerp(accent, Colors.white, .24)!,
      shadow: Color.lerp(accent, Colors.black, .8)!,
    ),
    ..._coverPalettes,
  ];
}

String _buildMonogram(String title, String author) {
  final titleWords = title
      .trim()
      .split(RegExp(r'\s+'))
      .where((word) => word.isNotEmpty)
      .take(2)
      .toList();
  if (titleWords.length >= 2) {
    return '${titleWords.first[0]}${titleWords.last[0]}'.toUpperCase();
  }
  if (titleWords.isNotEmpty && titleWords.first.length >= 2) {
    return titleWords.first.substring(0, 2).toUpperCase();
  }

  final fallback = author.trim();
  if (fallback.length >= 2) return fallback.substring(0, 2).toUpperCase();
  if (fallback.isNotEmpty) return fallback[0].toUpperCase();
  return 'FS';
}

int _stableHash(String value) {
  var hash = 0x811C9DC5;
  for (final unit in value.codeUnits) {
    hash ^= unit;
    hash = (hash * 16777619) & 0x7fffffff;
  }
  return hash;
}

double _fraction(int seed, int salt) {
  final value = (seed + (salt * 1103515245)) & 0x7fffffff;
  return value / 0x7fffffff;
}

double _quantizeFontSize(double value) {
  return math.max(.5, (value * 2).round() / 2);
}

@widgetbook.UseCase(name: 'Default', type: FicCover)
Widget buildFicCoverUseCase(BuildContext context) {
  return Center(
    child: FicCover(
      fic: Fic(
        id: '1',
        title: 'Manacled',
        author: 'SenLinYu',
        words: 370000,
        source: 'https://archiveofourown.org',
        status: FicStatus.complete,
        readStatus: ReadStatus.finished,
        tags: '[]',
        isDeleted: false,
        addedAt: DateTime.now().toUtc(),
        modifiedAt: DateTime.now().toUtc(),
      ),
      width: 120,
      height: 180,
    ),
  );
}
