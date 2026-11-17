import 'dart:math';

import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/widgets/app_back_button.dart';
import 'package:ficshelf/core/widgets/app_state_view.dart';
import 'package:ficshelf/core/widgets/custom_shimmer.dart';
import 'package:flutter_scatter/flutter_scatter.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class SettingsWordCloud extends StatelessWidget {
  const new({required this.tagsFuture, super.key});
  final Future<Map<String, int>> tagsFuture;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const M3EAppBar.top(leading: AppBackButton(), title: Text("Your Library's Tags")),
      body: FutureBuilder<Map<String, int>>(
        future: tagsFuture,
        builder: (context, snapshot) => Column(
          crossAxisAlignment: .stretch,
          children: [
            if (snapshot.connectionState == .waiting)
              const CustomShimmer(
                height: 300,
                width: .infinity,
              ).paddingSymmetric(horizontal: AppSpacing.xl).expanded()
            else if (snapshot.hasError)
              AppStateView(
                icon: M3EIcons.error_outline_rounded,
                iconColor: context.error,
                title: "Couldn't load tags",
                message: 'Try again in a moment.',
              ).expanded()
            else if (!snapshot.hasData || snapshot.data!.isEmpty)
              const AppStateView(
                icon: M3EIcons.sell_outlined,
                title: 'No tags yet',
                message: 'Tags from the fics in your library will appear here.',
              ).expanded()
            else
              InteractiveViewer(
                maxScale: 4,
                minScale: 0.5,
                child: FittedBox(
                  fit: .scaleDown,
                  child: Scatter(
                    fillGaps: true,
                    delegate: ArchimedeanSpiralScatterDelegate(ratio: 1),
                    children: _buildScatterItems(context, snapshot.data!),
                  ),
                ).paddingAll(AppSpacing.lg).toCenter(),
              ).expanded(),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildScatterItems(BuildContext context, Map<String, int> tagCounts) {
    final items = <Widget>[];
    if (tagCounts.isEmpty) return items;

    final maxCount = tagCounts.values.reduce(max);
    var minCount = tagCounts.values.reduce(min);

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
        style: M3ETheme.of(context).typeScale.bodyMedium
            .copyWith(fontSize: fontSize, fontWeight: .w700, color: color),
      );

      if (isRotated) {
        text = RotatedBox(quarterTurns: 1, child: text);
      }

      items.add(text);
    }

    return items;
  }
}
