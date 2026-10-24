import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/network/dto/fic_status.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/widgets/custom_shimmer.dart';
import 'package:intl/intl.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class DetailsQuickStats extends StatelessWidget {
  final bool isLoading;
  final Fic? fic;

  const DetailsQuickStats({super.key, required this.isLoading, required this.fic});

  @override
  Widget build(BuildContext context) {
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

    final wordCount = NumberFormat.compact().format(fic!.words);
    final chapterCount = fic!.chapters?.toString() ?? '?';
    final isComplete = fic!.status == FicStatus.complete;
    final statusLabel = fic!.status.label;
    final updatedDate = fic!.updatedAt != null
        ? DateFormat('MMM y').format(fic!.updatedAt!)
        : 'Unknown';

    final base = typeScale.labelLarge.copyWith(color: scheme.onSurfaceVariant);
    final statusColor = isComplete ? scheme.success : scheme.tertiary;

    return Text.rich(
      TextSpan(
        style: base,
        children: [
          TextSpan(text: '$wordCount words · $chapterCount chapters · '),
          TextSpan(
            text: statusLabel,
            style: base.copyWith(color: statusColor, fontWeight: .w700),
          ),
          TextSpan(text: ' · Updated $updatedDate'),
        ],
      ),
    ).paddingHorizontal(AppSpacing.lg);
  }
}
