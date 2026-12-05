import 'dart:collection';
import 'dart:math' as math;

import 'package:flutter/painting.dart';

/// Deterministic PRNG (Mulberry32) + FNV-1a hashing used to seed cover
/// templates. The same string always produces the same cover across
/// platforms, sessions, and restarts.
class CoverRandom {
  new(int seed) : _a = seed & 0xFFFFFFFF;
  int _a;

  double nextDouble() {
    _a = (_a + 0x6D2B79F5) & 0xFFFFFFFF;
    var t = _a;
    t = _imul(t ^ (t >>> 15), t | 1);
    t = (t + _imul(t ^ (t >>> 7), t | 61)) & 0xFFFFFFFF;
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296.0;
  }

  int nextInt(int max) => (nextDouble() * max).floor();

  T pick<T>(List<T> list) => list[nextInt(list.length)];

  int pickWeightedIndex(List<int> weights) {
    var total = 0;
    for (final w in weights) {
      assert(w >= 0, 'Weight must be non-negative');
      total += w;
    }
    assert(total > 0, 'Total weight must be positive');
    var target = nextDouble() * total;
    for (var i = 0; i < weights.length - 1; i++) {
      target -= weights[i];
      if (target < 0) return i;
    }
    return weights.length - 1;
  }

  /// 32-bit multiply split into 16-bit halves so no intermediate exceeds 2^53,
  /// keeping results identical on web, where ints are JS doubles.
  static int _imul(int a, int b) {
    final aHi = (a >>> 16) & 0xFFFF;
    final aLo = a & 0xFFFF;
    final bHi = (b >>> 16) & 0xFFFF;
    final bLo = b & 0xFFFF;
    final cross = (aHi * bLo + aLo * bHi) & 0xFFFF;
    return (cross * 0x10000 + aLo * bLo) & 0xFFFFFFFF;
  }

  /// 32-bit FNV-1a hash.
  static int hashString(String value) {
    var hash = 0x811C9DC5;
    for (final unit in value.codeUnits) {
      hash ^= unit;
      hash = _imul(hash, 0x01000193);
    }
    return hash;
  }
}

class TextPlacementConfig {
  const new({
    required this.width,
    required this.maxLines,
    required this.baseSize,
    required this.minSize,
    required this.lineHeight,
    required this.centerY,
    required this.style,
    required this.color,
    this.letterSpacing = 0.0,
    this.uppercase = false,
    this.align = .center,
    this.perLineScale = false,
  });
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
  final bool perLineScale;

  TextPlacementConfig copyWith({double? baseSize, int? maxLines, TextAlign? align}) =>
      TextPlacementConfig(
        width: width,
        maxLines: maxLines ?? this.maxLines,
        baseSize: baseSize ?? this.baseSize,
        minSize: minSize,
        lineHeight: lineHeight,
        centerY: centerY,
        style: style,
        color: color,
        letterSpacing: letterSpacing,
        uppercase: uppercase,
        align: align ?? this.align,
        perLineScale: perLineScale,
      );
}

class TextFitResult {
  const new({
    required this.fontSize,
    required this.lines,
    required this.lineYs,
    required this.lineHeight,
    required this.totalHeight,
    this.fontSizes = const [],
    this.lineWidths = const [],
  });
  final double fontSize;
  final List<String> lines;
  final List<double> lineYs;
  final double lineHeight;
  final double totalHeight;
  final List<double> fontSizes;
  final List<double> lineWidths;

  double get lastLineCenterY => lineYs.isNotEmpty ? lineYs.last : 0.0;

  double get top => lines.isEmpty ? 0 : lineYs.first - fontSizes.first * lineHeight / 2;

  double get bottom => lines.isEmpty ? 0 : lineYs.last + fontSizes.last * lineHeight / 2;

  double get maxLineWidth => lineWidths.fold(0.0, math.max);

  Rect bounds(double x, TextAlign align) {
    final w = maxLineWidth;
    final left = switch (align) {
      .center => x - w / 2,
      .right => x - w,
      _ => x,
    };
    return Rect.fromLTRB(left, top, left + w, bottom);
  }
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

  static TextFitResult fitText({required String rawText, required TextPlacementConfig config}) {
    final cacheKey =
        '${config.width}_${config.maxLines}_${config.baseSize}_${config.minSize}_${config.centerY}_${config.letterSpacing}_${config.lineHeight}_${config.uppercase}_${config.perLineScale}_${config.style.fontFamily}_${config.style.fontWeight}_${config.style.fontStyle}_$rawText';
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

  static List<String> _tokenize(String text) {
    final tokens = <String>[];
    final words = text.split(RegExp(r'\s+')).where((word) => word.isNotEmpty);

    for (final word in words) {
      var processed = word;
      if (processed.length > 12 && RegExp('[a-z][A-Z]').hasMatch(processed)) {
        processed = processed.replaceAllMapped(RegExp('([a-z])([A-Z])'), (m) => '${m[1]} ${m[2]}');
      }
      for (final part in processed.split(RegExp(r'\s+')).where((w) => w.isNotEmpty)) {
        final subparts = RegExp(r'([^\-_—:/]+[\-_—:/]?|[\-_—:/])')
            .allMatches(part)
            .map((m) => m.group(0)!)
            .where((s) => s.isNotEmpty)
            .toList();
        tokens.addAll(subparts.isNotEmpty ? subparts : [part]);
      }
    }
    return tokens;
  }

  static String _joinTokens(String current, String token) {
    if (current.isEmpty) return token;
    final noSpace =
        current.endsWith('-') ||
        current.endsWith('—') ||
        current.endsWith('–') ||
        current.endsWith('_') ||
        current.endsWith('/');
    return noSpace ? '$current$token' : '$current $token';
  }

  static List<String> _wrapTokens(List<String> tokens, double size, TextPlacementConfig config) {
    final lines = <String>[];
    var current = '';
    for (final token in tokens) {
      final candidate = _joinTokens(current, token);
      if (current.isEmpty || _measureWidth(candidate, size, config) <= config.width) {
        current = candidate;
      } else {
        lines.add(current);
        current = token;
      }
    }
    if (current.isNotEmpty) lines.add(current);
    return lines;
  }

  static List<String> _hyphenateOverlong(
    List<String> tokens,
    double size,
    TextPlacementConfig config,
  ) {
    const minPiece = 4;
    const minSplittableLength = 12;
    final out = <String>[];
    for (final token in tokens) {
      if (token.length < minSplittableLength) {
        out.add(token);
        continue;
      }
      var rest = token;
      while (_measureWidth(rest, size, config) > config.width && rest.length >= minPiece * 2) {
        var cut = rest.length - minPiece;
        while (cut > minPiece &&
            _measureWidth('${rest.substring(0, cut)}-', size, config) > config.width) {
          cut--;
        }
        out.add('${rest.substring(0, cut)}-');
        rest = rest.substring(cut);
      }
      out.add(rest);
    }
    return out;
  }

  static List<String> _balanceLines(List<String> lines, double size, TextPlacementConfig config) {
    if (lines.length != 2) return lines;
    final words0 = lines[0].split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    if (words0.length <= 1) return lines;

    final candidateWord = words0.last;
    final candLine0 = words0.sublist(0, words0.length - 1).join(' ');
    final candLine1 = '$candidateWord ${lines[1]}';

    final w0 = _measureWidth(candLine0, size, config);
    final w1 = _measureWidth(candLine1, size, config);

    if (w0 <= config.width && w1 <= config.width) {
      final oldDiff =
          (_measureWidth(lines[0], size, config) - _measureWidth(lines[1], size, config)).abs();
      final newDiff = (w0 - w1).abs();
      if (newDiff < oldDiff) {
        return [candLine0, candLine1];
      }
    }
    return lines;
  }

  static TextFitResult _computeFitText({
    required String rawText,
    required TextPlacementConfig config,
  }) {
    final text = config.uppercase ? rawText.toUpperCase() : rawText;
    final tokens = _tokenize(text);

    if (tokens.isEmpty) {
      return TextFitResult(
        fontSize: config.baseSize,
        lines: const [],
        lineYs: const [],
        lineHeight: config.lineHeight,
        totalHeight: 0,
      );
    }

    var low = config.minSize.round();
    var high = config.baseSize.round();
    var bestSize = low;

    bool fitsAt(double size) {
      final lines = _wrapTokens(tokens, size, config);
      if (lines.length > config.maxLines) return false;
      for (final line in lines) {
        if (_measureWidth(line, size, config) > config.width) {
          return false;
        }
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

    final fontSize = bestSize.toDouble();
    var fittedLines = _wrapTokens(
      fitsAt(fontSize) || config.maxLines == 1
          ? tokens
          : _hyphenateOverlong(tokens, fontSize, config),
      fontSize,
      config,
    );
    fittedLines = _balanceLines(fittedLines, fontSize, config);

    if (fittedLines.length > config.maxLines) {
      fittedLines = fittedLines.sublist(0, config.maxLines);
      var last = fittedLines.last;
      while (last.isNotEmpty && _measureWidth('$last…', fontSize, config) > config.width) {
        last = last.substring(0, last.length - 1).trimRight();
      }
      last = _backToWordBoundary(fittedLines.last, last);
      fittedLines[fittedLines.length - 1] = '${last.replaceFirst(RegExp(r'[\-_—:/]+$'), '')}…';
    }

    final firstOverflow = fittedLines.indexWhere(
      (line) => _measureWidth(line, fontSize, config) > config.width,
    );
    if (firstOverflow != -1) {
      fittedLines = [
        ...fittedLines.take(firstOverflow),
        _truncateToFit(fittedLines[firstOverflow], fontSize, config),
      ];
    }

    final fontSizes = <double>[];
    if (!config.perLineScale) {
      for (var i = 0; i < fittedLines.length; i++) {
        fontSizes.add(fontSize);
      }
    } else {
      final maxAllowed = math.min(config.baseSize + 2.0, fontSize * 1.35);
      for (final line in fittedLines) {
        if (line.isEmpty) {
          fontSizes.add(fontSize);
          continue;
        }
        var s = fontSize;
        while (s < maxAllowed) {
          if (_measureWidth(line, s + 1.0, config) <= config.width * 0.95) {
            s += 1.0;
          } else {
            break;
          }
        }
        fontSizes.add(s);
      }
    }

    var totalHeight = 0.0;
    for (var i = 0; i < fittedLines.length; i++) {
      totalHeight += fontSizes[i] * config.lineHeight;
    }

    final lineYs = <double>[];
    var accumY = config.centerY - (totalHeight / 2.0);
    for (var i = 0; i < fittedLines.length; i++) {
      final lh = fontSizes[i] * config.lineHeight;
      lineYs.add(accumY + (lh / 2.0));
      accumY += lh;
    }

    return TextFitResult(
      fontSize: fontSize,
      lines: fittedLines,
      lineYs: lineYs,
      lineHeight: config.lineHeight,
      totalHeight: totalHeight,
      fontSizes: fontSizes,
      lineWidths: [
        for (final (i, line) in fittedLines.indexed) _measureWidth(line, fontSizes[i], config),
      ],
    );
  }

  static String _truncateToFit(String line, double fontSize, TextPlacementConfig config) {
    if (_measureWidth(line, fontSize, config) <= config.width) return line;
    var truncated = line.endsWith('…') ? line.substring(0, line.length - 1) : line;
    while (truncated.isNotEmpty && _measureWidth('$truncated…', fontSize, config) > config.width) {
      truncated = truncated.substring(0, truncated.length - 1).trimRight();
    }
    return '${_backToWordBoundary(line, truncated)}…';
  }

  static String _backToWordBoundary(String original, String cut) {
    final cutMidWord = cut.length < original.length && original[cut.length] != ' ';
    final lastSpace = cut.lastIndexOf(' ');
    if (!cutMidWord || lastSpace <= 0) return cut;
    return cut.substring(0, lastSpace).trimRight();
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
      final size = result.fontSizes.length > i ? result.fontSizes[i] : result.fontSize;

      final painter = TextPainter(
        text: TextSpan(
          text: line,
          style: config.style.copyWith(
            fontSize: size,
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
}
