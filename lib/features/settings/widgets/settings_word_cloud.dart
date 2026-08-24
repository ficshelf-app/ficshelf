import 'dart:math';

import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/widgets/custom_shimmer.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_scatter/flutter_scatter.dart';

class SettingsWordCloud extends StatelessWidget {
  final Future<Map<String, int>> tagsFuture;

  const SettingsWordCloud({super.key, required this.tagsFuture});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Your Library's Tags")),
      body: FutureBuilder<Map<String, int>>(
        future: tagsFuture,
        builder: (context, snapshot) => Column(
          crossAxisAlignment: .stretch,
          children: [
            if (snapshot.connectionState == .waiting)
              const CustomShimmer(
                height: 300,
                width: .infinity,
              ).paddingSymmetric(horizontal: 24).expanded()
            else if (snapshot.hasError)
              Text("Error: ${snapshot.error}").toCenter().paddingSymmetric(vertical: 48).expanded()
            else if (!snapshot.hasData || snapshot.data!.isEmpty)
              const Text("No tags found in your library.")
                  .toCenter()
                  .paddingSymmetric(vertical: 48)
                  .expanded()
            else
              InteractiveViewer(
                maxScale: 4.0,
                minScale: 0.5,
                child: FittedBox(
                  fit: .scaleDown,
                  child: Scatter(
                    fillGaps: true,
                    delegate: ArchimedeanSpiralScatterDelegate(ratio: 1.0),
                    children: _buildScatterItems(context, snapshot.data!),
                  ),
                ).paddingAll(16).toCenter(),
              ).expanded(),
          ],
        ),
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
      context.primary.alphaPercent(70),
      context.secondary.alphaPercent(70),
      context.tertiary.alphaPercent(70),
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
