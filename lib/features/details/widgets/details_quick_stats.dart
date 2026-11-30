import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/model/fic_status.dart';
import 'package:ficshelf/core/utils/app_haptics.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/utils/word_equivalents.dart';
import 'package:ficshelf/core/widgets/custom_shimmer.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:intl/intl.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class DetailsQuickStats extends HookWidget {
  const new({required this.isLoading, required this.fic, super.key});
  final bool isLoading;
  final Fic? fic;

  @override
  Widget build(BuildContext context) {
    final unit = useState(WordUnit.words);

    if (isLoading) {
      return const CustomShimmer(
        height: 64,
        width: .infinity,
        radius: AppRadius.lg,
      ).paddingHorizontal(AppSpacing.lg);
    }

    if (fic == null) return const SizedBox.shrink();

    final theme = M3ETheme.of(context);
    final scheme = theme.colorScheme;
    final typeScale = theme.typeScale;

    final wordLabel = unit.value.formatCompactInline(fic!.words);
    final chapterCount = fic!.chapters?.toString() ?? '?';
    final isComplete = fic!.status == FicStatus.complete;
    final statusLabel = fic!.status.label;
    final updatedDate = fic!.updatedAt != null
        ? DateFormat('MMM y').format(fic!.updatedAt!)
        : 'Unknown';

    final base = typeScale.labelLarge.copyWith(color: scheme.onSurfaceVariant);
    final statusColor = isComplete ? scheme.success : scheme.tertiary;

    return GestureDetector(
      behavior: .opaque,
      onTap: () {
        AppHaptics.step();
        unit.value = unit.value.next;
      },
      child: Text.rich(
        TextSpan(
          style: base,
          children: [
            TextSpan(text: '$wordLabel · $chapterCount chapters · '),
            TextSpan(
              text: statusLabel,
              style: theme.typography.emphasized.labelLarge.copyWith(color: statusColor),
            ),
            TextSpan(text: ' · Updated $updatedDate'),
          ],
        ),
      ),
    ).paddingHorizontal(AppSpacing.lg);
  }
}
