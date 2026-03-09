import 'dart:math';

import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/database/fics_dao.dart';
import 'package:ficshelf/injector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_scatter/flutter_scatter.dart';
import 'package:ficshelf/components/custom_shimmer.dart';

class SettingsWordCloud extends HookWidget {
  const SettingsWordCloud({super.key});

  @override
  Widget build(BuildContext context) {
    final db = getIt<FicsDao>();
    final tagsFuture = useMemoized(() => db.getTagWordCloud());
    final tagsSnapshot = useFuture(tagsFuture);

    final scatterItems = useMemoized(
      () => tagsSnapshot.hasData ? _buildScatterItems(context, tagsSnapshot.data!) : <Widget>[],
      [tagsSnapshot.data],
    );

    return Scaffold(
      appBar: AppBar(title: const Text("Your Library's Tags")),
      body: Column(
        crossAxisAlignment: .stretch,
        children: [
          if (tagsSnapshot.connectionState == .waiting)
            const CustomShimmer(
              height: 300,
              width: .infinity,
            ).paddingSymmetric(horizontal: 24).expanded()
          else if (tagsSnapshot.hasError)
            Center(
              child: Text("Error: ${tagsSnapshot.error}"),
            ).paddingSymmetric(vertical: 48).expanded()
          else if (!tagsSnapshot.hasData || tagsSnapshot.data!.isEmpty)
            const Center(
              child: Text("No tags found in your library."),
            ).paddingSymmetric(vertical: 48).expanded()
          else
            InteractiveViewer(
              maxScale: 4.0,
              minScale: 0.5,
              child: Center(
                child: Padding(
                  padding: const .all(16.0),
                  child: FittedBox(
                    fit: .scaleDown,
                    child: Scatter(
                      fillGaps: true,
                      delegate: ArchimedeanSpiralScatterDelegate(ratio: 1.0),
                      children: scatterItems,
                    ),
                  ),
                ),
              ),
            ).expanded(),
        ],
      ),
    );
  }

  List<Widget> _buildScatterItems(BuildContext context, Map<String, int> tagCounts) {
    final items = <Widget>[];
    if (tagCounts.isEmpty) return items;

    int maxCount = tagCounts.values.reduce(max);
    int minCount = tagCounts.values.reduce(min);

    // Safety check to avoid division by zero
    if (maxCount == minCount) {
      minCount = 0;
    }

    final colors = [
      context.primary,
      context.secondary,
      context.tertiary,
      context.error,
      context.primary.withValues(alpha: 0.7),
      context.secondary.withValues(alpha: 0.7),
      context.tertiary.withValues(alpha: 0.7),
    ];
    final random = Random();

    for (final entry in tagCounts.entries) {
      final tag = entry.key;
      final count = entry.value;

      // Scale text size based on tag count
      // Using square root to make even slightly more frequent words noticeably bigger
      final weight = sqrt((count - minCount) / (maxCount - minCount));
      final fontSize = 12.0 + (36.0 * weight);
      final color = colors[random.nextInt(colors.length)];
      final isRotated = random.nextDouble() > 0.7;

      Widget text = Text(
        tag,
        style: TextStyle(fontSize: fontSize, fontWeight: .bold, color: color),
      );

      if (isRotated) {
        text = RotatedBox(quarterTurns: 1, child: text);
      }

      items.add(text);
    }

    return items;
  }
}
