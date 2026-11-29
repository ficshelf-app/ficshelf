import 'dart:math';

import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/utils/user_message.dart';
import 'package:ficshelf/core/widgets/app_back_button.dart';
import 'package:ficshelf/core/widgets/app_state_view.dart';
import 'package:ficshelf/core/widgets/custom_shimmer.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_scatter/flutter_scatter.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class SettingsWordCloud extends HookWidget {
  const new({required this.loadTags, super.key});
  final Future<Map<String, int>> Function() loadTags;

  @override
  Widget build(BuildContext context) {
    final tagsFuture = useState(useMemoized(loadTags));
    final snapshot = useFuture(tagsFuture.value);

    return Scaffold(
      appBar: const M3EAppBar.top(leading: AppBackButton(), title: Text("Your library's tags")),
      body: Column(
        crossAxisAlignment: .stretch,
        children: [
          if (snapshot.connectionState == .waiting)
            const CustomShimmer(
              height: 300,
              width: .infinity,
            ).paddingSymmetric(horizontal: AppSpacing.xl).expanded()
          else if (snapshot.hasError)
            AppStateView.error(
              title: "Couldn't load tags",
              message: userMessage(snapshot.error),
              onRetry: () => tagsFuture.value = loadTags(),
            ).expanded()
          else if (!snapshot.hasData || snapshot.data!.isEmpty)
            const AppStateView(
              icon: M3EIcons.sell_rounded,
              title: 'No tags yet',
              message: 'Tags from the fics in your library will appear here.',
            ).expanded()
          else
            InteractiveViewer(
              maxScale: 4,
              minScale: 0.5,
              child: FittedBox(
                fit: .scaleDown,
                child: _WordCloudItems(tagCounts: snapshot.data!),
              ).paddingAll(AppSpacing.lg).toCenter(),
            ).expanded(),
        ],
      ),
    );
  }
}

class _WordCloudItems extends StatelessWidget {
  const new({required this.tagCounts});
  final Map<String, int> tagCounts;

  @override
  Widget build(BuildContext context) {
    final theme = M3ETheme.of(context);
    final scheme = theme.colorScheme;
    final colors = [
      scheme.primary,
      scheme.secondary,
      scheme.tertiary,
      scheme.error,
      scheme.primary.alphaPercent(70),
      scheme.secondary.alphaPercent(70),
      scheme.tertiary.alphaPercent(70),
    ];

    final maxCount = tagCounts.values.reduce(max);
    final rawMinCount = tagCounts.values.reduce(min);
    final minCount = maxCount == rawMinCount ? 0 : rawMinCount;

    return Scatter(
      fillGaps: true,
      delegate: ArchimedeanSpiralScatterDelegate(ratio: 1),
      children: [
        for (final MapEntry(key: tag, value: count) in tagCounts.entries)
          _buildTag(tag, count, minCount, maxCount, colors, theme),
      ],
    );
  }

  Widget _buildTag(
    String tag,
    int count,
    int minCount,
    int maxCount,
    List<Color> colors,
    M3EThemeData theme,
  ) {
    final random = Random(tag.hashCode);
    final emphasis = sqrt((count - minCount) / (maxCount - minCount));
    final text = Text(
      tag,
      style: theme.typeScale.bodyMedium.copyWith(
        fontSize: 12.0 + (36.0 * emphasis),
        fontWeight: .w700,
        color: colors[random.nextInt(colors.length)],
      ),
    );
    final isRotated = random.nextDouble() > 0.7;
    return isRotated ? RotatedBox(quarterTurns: 1, child: text) : text;
  }
}
