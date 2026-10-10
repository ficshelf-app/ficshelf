import 'dart:collection';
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
  static final LinkedHashMap<String, TextFitResult> _textFitCache = LinkedHashMap();
  static const int _maxCachedTextFits = 600;
  static final TextPainter _measuringPainter = TextPainter(
    textDirection: TextDirection.ltr,
    maxLines: 1,
  );

  static void clearCache() {
    _textFitCache.clear();
  }

  static TextFitResult fitText({required String rawText, required TextPlacementConfig config}) {
    final cacheKey =
        '${config.width}_${config.maxLines}_${config.baseSize}_${config.minSize}_${config.centerY}_${config.letterSpacing}_${config.lineHeight}_${config.uppercase}_$rawText';
    final cached = _textFitCache.remove(cacheKey);
    if (cached != null) {
      _textFitCache[cacheKey] = cached;
      return cached;
    }

    final result = _computeFitText(rawText: rawText, config: config);
    while (_textFitCache.length >= _maxCachedTextFits) {
      _textFitCache.remove(_textFitCache.keys.first);
    }
    _textFitCache[cacheKey] = result;
    return result;
  }

  static TextFitResult _computeFitText({
    required String rawText,
    required TextPlacementConfig config,
  }) {
    final text = config.uppercase ? rawText.toUpperCase() : rawText;
    final words = text.split(RegExp(r'\s+')).where((word) => word.isNotEmpty).toList();

    if (words.isEmpty) {
      return TextFitResult(
        fontSize: config.baseSize,
        lines: const [],
        lineYs: const [],
        lineHeight: config.lineHeight,
        totalHeight: 0,
      );
    }

    int low = config.minSize.round();
    int high = config.baseSize.round();
    int bestSize = low;

    bool fitsAt(double size) {
      var lineCount = 0;
      var current = '';
      for (final word in words) {
        final candidate = current.isEmpty ? word : '$current $word';
        if (current.isEmpty || _measureWidth(candidate, size, config) <= config.width) {
          current = candidate;
        } else {
          lineCount++;
          if (lineCount > config.maxLines) return false;
          current = word;
        }
      }
      if (current.isNotEmpty) {
        lineCount++;
        if (lineCount > config.maxLines) return false;
      }
      if (_measureWidth(current, size, config) > config.width + 0.75) {
        return false;
      }
      return true;
    }

    while (low <= high) {
      final mid = (low + high) ~/ 2;
      if (fitsAt(mid.toDouble())) {
        bestSize = mid;
        low = mid + 1;
      } else {
        high = mid - 1;
      }
    }

    final double fontSize = bestSize.toDouble();
    var fittedLines = <String>[];
    var current = '';

    for (final word in words) {
      final candidate = current.isEmpty ? word : '$current $word';
      if (current.isEmpty || _measureWidth(candidate, fontSize, config) <= config.width) {
        current = candidate;
      } else {
        fittedLines.add(current);
        current = word;
      }
    }
    if (current.isNotEmpty) fittedLines.add(current);

    if (fittedLines.length > config.maxLines) {
      fittedLines = fittedLines.sublist(0, config.maxLines);
      var last = fittedLines.last;
      while (last.isNotEmpty && _measureWidth('$last…', fontSize, config) > config.width) {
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
    if (_measureWidth(line, fontSize, config) <= config.width) return line;
    var truncated = line;
    while (truncated.isNotEmpty && _measureWidth('$truncated…', fontSize, config) > config.width) {
      truncated = truncated.substring(0, truncated.length - 1).trimRight();
    }
    return '$truncated…';
  }

  static double _measureWidth(String text, double fontSize, TextPlacementConfig config) {
    _measuringPainter.text = TextSpan(
      text: text,
      style: config.style.copyWith(
        fontSize: fontSize,
        letterSpacing: config.letterSpacing,
        height: config.lineHeight,
      ),
    );
    _measuringPainter.layout();
    return _measuringPainter.width;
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
