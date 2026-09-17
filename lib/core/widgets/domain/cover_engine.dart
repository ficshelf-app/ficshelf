import 'dart:math' as math;

import 'package:flutter/painting.dart';

/// Deterministic PRNG (Mulberry32) + FNV-1a hashing used to seed cover
/// templates. The same string always produces the same cover across
/// platforms, sessions, and restarts.
class CoverRandom {
  int _a;

  CoverRandom(int seed) : _a = seed & 0xFFFFFFFF;

  double nextDouble() {
    _a = (_a + 0x6D2B79F5) & 0xFFFFFFFF;
    var t = _a;
    t = _imul(t ^ (t >>> 15), t | 1);
    t = (t + _imul(t ^ (t >>> 7), t | 61)) & 0xFFFFFFFF;
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296.0;
  }

  int nextInt(int max) => (nextDouble() * max).floor();

  double range(double min, double max) => min + nextDouble() * (max - min);

  T pick<T>(List<T> list) => list[nextInt(list.length)];

  static int _imul(int a, int b) => ((a & 0xFFFFFFFF) * (b & 0xFFFFFFFF)) & 0xFFFFFFFF;

  /// 32-bit FNV-1a hash.
  static int hashString(String value) {
    var hash = 0x811C9DC5;
    for (final unit in value.codeUnits) {
      hash ^= unit;
      hash = (hash * 0x01000193) & 0xFFFFFFFF;
    }
    return hash;
  }
}

class TextPlacementConfig {
  final double width;
  final int maxLines;
  final double baseSize;
  final double minSize;
  final double lineHeight;
  final double letterSpacing;
  final bool uppercase;
  final double centerY;
  final TextAlign align;
  final TextStyle style;
  final Color color;

  const TextPlacementConfig({
    required this.width,
    required this.maxLines,
    required this.baseSize,
    required this.minSize,
    required this.lineHeight,
    this.letterSpacing = 0.0,
    this.uppercase = false,
    required this.centerY,
    this.align = .center,
    required this.style,
    required this.color,
  });
}

class TextFitResult {
  final double fontSize;
  final List<String> lines;
  final List<double> lineYs;
  final double lineHeight;
  final double totalHeight;

  const TextFitResult({
    required this.fontSize,
    required this.lines,
    required this.lineYs,
    required this.lineHeight,
    required this.totalHeight,
  });

  double get lastLineCenterY => lineYs.isNotEmpty ? lineYs.last : 0.0;
}

/// Downscaling, wrapping, and ellipsis truncation for cover text, measured
/// against the virtual 300x450 cover canvas.
abstract final class CoverTextEngine {
  static TextFitResult fitText({required String rawText, required TextPlacementConfig config}) {
    final text = config.uppercase ? rawText.toUpperCase() : rawText;
    final words = text.split(RegExp(r'\s+')).where((word) => word.isNotEmpty).toList();

    double fontSize = config.baseSize;
    var fittedLines = <String>[];

    for (; fontSize >= config.minSize; fontSize -= 1.0) {
      fittedLines = [];
      var current = '';

      for (final word in words) {
        final candidate = current.isEmpty ? word : '$current $word';
        if (current.isEmpty || _measurePainter(candidate, fontSize, config).width <= config.width) {
          current = candidate;
        } else {
          fittedLines.add(current);
          current = word;
        }
      }
      if (current.isNotEmpty) fittedLines.add(current);

      var overflow = false;
      for (final line in fittedLines) {
        if (_measurePainter(line, fontSize, config).width > config.width + 0.75) {
          overflow = true;
          break;
        }
      }

      if (fittedLines.length <= config.maxLines && !overflow) break;
    }

    if (fontSize < config.minSize) fontSize = config.minSize;

    if (fittedLines.length > config.maxLines) {
      fittedLines = fittedLines.sublist(0, config.maxLines);
      var last = fittedLines.last;
      while (last.isNotEmpty && _measurePainter('$last…', fontSize, config).width > config.width) {
        last = last.substring(0, last.length - 1).trimRight();
      }
      fittedLines[fittedLines.length - 1] = '$last…';
    }

    // Hard-truncate any line that still overflows at the minimum size —
    // a single unbroken word (e.g. a long username) can never be wrapped
    // and would otherwise spill past the cover edge.
    fittedLines = [for (final line in fittedLines) _truncateToFit(line, fontSize, config)];

    final totalHeight = fittedLines.length * fontSize * config.lineHeight;
    final lineYs = <double>[];
    for (var i = 0; i < fittedLines.length; i++) {
      lineYs.add(config.centerY - (totalHeight / 2.0) + (fontSize * config.lineHeight * (i + 0.5)));
    }

    return TextFitResult(
      fontSize: fontSize,
      lines: fittedLines,
      lineYs: lineYs,
      lineHeight: config.lineHeight,
      totalHeight: totalHeight,
    );
  }

  /// Returns [line] unchanged if it fits [config.width] at [fontSize];
  /// otherwise hard-trims it and appends an ellipsis.
  static String _truncateToFit(String line, double fontSize, TextPlacementConfig config) {
    if (_measurePainter(line, fontSize, config).width <= config.width) return line;
    var truncated = line;
    while (truncated.isNotEmpty &&
        _measurePainter('$truncated…', fontSize, config).width > config.width) {
      truncated = truncated.substring(0, truncated.length - 1).trimRight();
    }
    return '$truncated…';
  }

  static TextPainter _measurePainter(String text, double fontSize, TextPlacementConfig config) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: config.style.copyWith(
          fontSize: fontSize,
          letterSpacing: config.letterSpacing,
          height: config.lineHeight,
        ),
      ),
      textDirection: .ltr,
      maxLines: 1,
    )..layout();
    return painter;
  }

  static void drawFittedText(
    Canvas canvas, {
    required TextFitResult result,
    required TextPlacementConfig config,
    required double x,
  }) {
    for (var i = 0; i < result.lines.length; i++) {
      final line = result.lines[i];
      final y = result.lineYs[i];

      final painter = TextPainter(
        text: TextSpan(
          text: line,
          style: config.style.copyWith(
            fontSize: result.fontSize,
            color: config.color,
            letterSpacing: config.letterSpacing,
            height: config.lineHeight,
          ),
        ),
        textDirection: .ltr,
      )..layout();

      var drawX = x;
      if (config.align == .center) {
        drawX = x - (painter.width / 2.0);
      } else if (config.align == .right) {
        drawX = x - painter.width;
      }

      painter.paint(canvas, Offset(drawX, y - (painter.height / 2.0)));
    }
  }

  static double clampScale(double value, double min, double max) =>
      math.min(max, math.max(min, value));
}
