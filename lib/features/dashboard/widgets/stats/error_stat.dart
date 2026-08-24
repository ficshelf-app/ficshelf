import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class ErrorStat extends StatelessWidget {
  final String title;
  final bool isTop;
  final bool isBottom;
  final bool isLeft;
  final bool isRight;

  const ErrorStat({
    super.key,
    required this.title,
    this.isTop = true,
    this.isBottom = true,
    this.isLeft = true,
    this.isRight = true,
  });

  @override
  Widget build(BuildContext context) {
    final theme = M3ETheme.of(context);
    final scheme = theme.colorScheme;
    final typeScale = theme.typeScale;

    return Card(
      elevation: 0,
      margin: .zero,
      clipBehavior: .hardEdge,
      color: scheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: .only(
          topLeft: isTop && isLeft
              ? const Radius.circular(AppRadius.lg)
              : const Radius.circular(AppRadius.cornerJoin),
          topRight: isTop && isRight
              ? const Radius.circular(AppRadius.lg)
              : const Radius.circular(AppRadius.cornerJoin),
          bottomLeft: isBottom && isLeft
              ? const Radius.circular(AppRadius.lg)
              : const Radius.circular(AppRadius.cornerJoin),
          bottomRight: isBottom && isRight
              ? const Radius.circular(AppRadius.lg)
              : const Radius.circular(AppRadius.cornerJoin),
        ),
      ),
      child: Row(
        crossAxisAlignment: .center,
        children: [
          Icon(M3EIcons.error_outline, size: 40, color: scheme.primary),
          const SizedBox(width: AppSpacing.lg),
          Column(
            crossAxisAlignment: .start,
            mainAxisAlignment: .center,
            children: [
              Text(title, style: typeScale.bodyMedium),
              Text('Error', style: typeScale.titleLarge),
            ],
          ),
        ],
      ).paddingAll(AppSpacing.lg),
    );
  }
}
