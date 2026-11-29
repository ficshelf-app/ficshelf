import 'dart:math' as math;

import 'package:ficshelf/core/widgets/domain/cover_engine.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

@visibleForTesting
void Function(CoverStackLayout layout)? debugCoverStackSink;

enum StackAnchor { top, center, bottom }

enum StackRole { title, author, other }

sealed class StackItem {
  const new();
}

final class StackText extends StackItem {
  const new(this.text, this.config, {this.role = .other});
  final String text;
  final TextPlacementConfig config;
  final StackRole role;
}

/// Horizontal divider sized proportionally to the widest fitted title line.
final class StackRule extends StackItem {
  const new({
    required this.height,
    required this.paint,
    this.widthFactor = 0.4,
    this.minWidth = 32,
  });
  final double height;
  final void Function(Canvas canvas, Rect rect) paint;
  final double widthFactor;
  final double minWidth;
}

/// Vertical gap scaled to adjacent text size, floored at 10 canvas units.
final class StackGap extends StackItem {
  const new([this.factor = 0.6]);
  final double factor;
}

class CoverStackLayout {
  const new({required this.zone, required this.rects, required this.paint});
  final Rect zone;
  final List<Rect> rects;
  final void Function(Canvas canvas) paint;

  bool get overflows => rects.any((r) => !_contains(zone, r));

  static bool _contains(Rect outer, Rect inner) =>
      inner.left >= outer.left - 0.5 &&
      inner.right <= outer.right + 0.5 &&
      inner.top >= outer.top - 0.5 &&
      inner.bottom <= outer.bottom + 0.5;
}

abstract final class CoverStack {
  /// Measures and positions [items] inside [zone] without overlaps. On
  /// overflow it shrinks title size, then author size, then cuts title lines,
  /// then author lines (minimum one line).
  static CoverStackLayout layout({
    required Rect zone,
    required List<StackItem> items,
    StackAnchor anchor = .center,
    TextAlign align = .center,
    bool recordDebug = true,
  }) {
    final x = align == .left ? zone.left : zone.center.dx;
    final configs = <int, TextPlacementConfig>{
      for (final (i, item) in items.indexed)
        if (item is StackText) i: item.config.copyWith(align: align, centerY: 0),
    };
    TextFitResult fit(int i) =>
        CoverTextEngine.fitText(rawText: (items[i] as StackText).text, config: configs[i]!);
    final fits = {for (final i in configs.keys) i: fit(i)};

    double gapAt(int i) {
      final prev = i > 0 ? fits[i - 1] : null;
      final next = i + 1 < items.length ? fits[i + 1] : null;
      final size = switch ((prev, next)) {
        (final p?, _) when p.lines.isNotEmpty => p.fontSizes.last,
        (_, final n?) when n.lines.isNotEmpty => n.fontSizes.first,
        _ => 0.0,
      };
      return math.max(10, (items[i] as StackGap).factor * size);
    }

    double heightOf(int i) => switch (items[i]) {
      StackText() => fits[i]!.bottom - fits[i]!.top,
      StackRule(:final height) => height,
      StackGap() => gapAt(i),
    };
    double total() =>
        [for (var i = 0; i < items.length; i++) heightOf(i)].fold(0.0, (a, b) => a + b);

    Iterable<int> withRole(StackRole role) =>
        configs.keys.where((i) => (items[i] as StackText).role == role);
    void shrink(
      StackRole role,
      TextPlacementConfig Function(TextPlacementConfig) step,
      bool Function(TextPlacementConfig) canStep,
    ) {
      for (final i in withRole(role)) {
        while (total() > zone.height && canStep(configs[i]!)) {
          configs[i] = step(configs[i]!);
          fits[i] = fit(i);
        }
      }
    }

    const shrinkOrder = [StackRole.title, StackRole.author];
    for (final role in shrinkOrder) {
      shrink(role, (c) => c.copyWith(baseSize: c.baseSize - 1), (c) => c.baseSize > c.minSize);
    }
    for (final role in shrinkOrder) {
      shrink(role, (c) => c.copyWith(maxLines: c.maxLines - 1), (c) => c.maxLines > 1);
    }

    final height = total();
    var y = switch (anchor) {
      _ when height >= zone.height => zone.top,
      .top => zone.top,
      .center => zone.top + (zone.height - height) / 2,
      .bottom => zone.bottom - height,
    };

    final titleWidth = withRole(.title).map((i) => fits[i]!.maxLineWidth).fold(0.0, math.max);
    final textLeft = configs.keys
        .map((i) => fits[i]!.bounds(x, align).left)
        .fold(zone.right, math.min);

    final rects = <Rect>[];
    final painters = <void Function(Canvas)>[];
    for (var i = 0; i < items.length; i++) {
      final h = heightOf(i);
      switch (items[i]) {
        case StackText():
          final res = fits[i]!;
          final config = configs[i]!;
          final dy = y - res.top;
          if (res.lines.isNotEmpty) {
            rects.add(res.bounds(x, align).shift(Offset(0, dy)));
          }
          painters.add((canvas) {
            canvas
              ..save()
              ..translate(0, dy);
            CoverTextEngine.drawFittedText(canvas, result: res, config: config, x: x);
            canvas.restore();
          });
        case final StackRule rule:
          final w = (rule.widthFactor * titleWidth).clamp(rule.minWidth, zone.width);
          final left = align == .left ? math.min(textLeft, zone.right - w) : x - w / 2;
          final rect = Rect.fromLTWH(left, y, w, h);
          rects.add(rect);
          painters.add((canvas) => rule.paint(canvas, rect));
        case StackGap():
      }
      y += h;
    }

    final layout = CoverStackLayout(
      zone: zone,
      rects: rects,
      paint: (canvas) {
        for (final p in painters) {
          p(canvas);
        }
      },
    );
    if (recordDebug) debugCoverStackSink?.call(layout);
    return layout;
  }

  static CoverStackLayout draw(
    Canvas canvas, {
    required Rect zone,
    required List<StackItem> items,
    StackAnchor anchor = .center,
    TextAlign align = .center,
  }) {
    final l = layout(zone: zone, items: items, anchor: anchor, align: align);
    l.paint(canvas);
    return l;
  }
}
