import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/button_colors.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/utils/destructive_style.dart';
import 'package:ficshelf/core/widgets/sealed_header.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class TrashSummary extends StatelessWidget {
  const new({required this.count, required this.onRestoreAll, required this.onClearAll, super.key});
  final int count;
  final VoidCallback onRestoreAll;
  final VoidCallback onClearAll;

  @override
  Widget build(BuildContext context) {
    final theme = M3ETheme.of(context);
    final scheme = theme.colorScheme;
    final typeScale = theme.typeScale;

    return SealedHeader(
      color: scheme.tertiaryContainer,
      sealTop: -28,
      sealRight: -14,
      seal: SealBadge(
        kind: .ghostish,
        width: 100,
        height: 132,
        color: scheme.tertiary,
        icon: M3EIcons.delete_outline_rounded,
        iconColor: scheme.onTertiary,
        padding: const .only(top: AppSpacing.md, right: AppSpacing.xs),
      ),
      child: Column(
        crossAxisAlignment: .start,
        spacing: AppSpacing.xl,
        children: [
          Column(
            crossAxisAlignment: .start,
            spacing: AppSpacing.xs,
            children: [
              Transform.translate(
                offset: const Offset(-4, 0),
                child: Text(
                  '$count',
                  style: typeScale.displayLarge.copyWith(
                    fontWeight: AppWeight.bold,
                    height: 1,
                    color: scheme.onTertiaryContainer,
                  ),
                ),
              ),
              Text(
                count == 1 ? 'fic in the trash' : 'fics in the trash',
                style: typeScale.titleLarge.copyWith(
                  fontWeight: AppWeight.bold,
                  color: scheme.onTertiaryContainer,
                ),
              ),
              Text(
                'Tap a fic to open it, or use its menu to delete it permanently.',
                style: typeScale.bodyMedium.copyWith(color: scheme.onTertiaryContainer),
              ),
            ],
          ),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              M3EButton.icon(
                onPressed: onRestoreAll,
                icon: const Icon(M3EIcons.settings_backup_restore_rounded),
                label: const Text('Restore all'),
                decoration: buttonColors(scheme.tertiary, scheme.onTertiary),
              ),
              M3EButton.icon(
                style: M3EButtonStyle.tonal,
                onPressed: onClearAll,
                icon: const Icon(M3EIcons.delete_sweep_rounded),
                label: const Text('Clear all'),
                decoration: destructiveTonal(scheme),
              ),
            ],
          ),
        ],
      ),
    ).paddingLTRB(AppSpacing.sm, AppSpacing.xs, AppSpacing.sm, AppSpacing.lg);
  }
}
