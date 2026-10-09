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

    final content = Column(
      crossAxisAlignment: .start,
      mainAxisSize: .min,
      children: [
        Row(
          mainAxisAlignment: .spaceBetween,
          children: [
            Text(title, style: typeScale.titleSmall.copyWith(color: scheme.onSurfaceVariant)),
            Icon(M3EIcons.error_outline, size: 20, color: scheme.error),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          '—',
          style: typeScale.headlineLarge.copyWith(fontWeight: .w800, color: scheme.error),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text('Unavailable', style: typeScale.bodySmall.copyWith(color: scheme.error)),
      ],
    ).paddingAll(AppSpacing.lg);

    return M3ECard(
      variant: .filled,
      elevation: 0,
      padding: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      color: scheme.surfaceContainerLow,
      borderRadius: BorderRadius.only(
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
      child: content,
    );
  }
}
