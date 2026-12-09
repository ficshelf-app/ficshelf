import 'dart:async';

import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/database/refresh_dao.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/widgets/m3e_surfaces.dart';
import 'package:ficshelf/features/dashboard/widgets/fic_updates_sheet.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class FicUpdatesSummary extends HookWidget {
  const new({required this.updates, required this.onMarkSeen, required this.onOpenFic, super.key});
  final List<UnseenUpdateFic> updates;
  final Future<void> Function(Iterable<String> ficIds) onMarkSeen;
  final void Function(String ficId) onOpenFic;

  String get _text => switch (updates) {
    [(:final fic, update: .newChapters)] => '${fic.title} has new chapters',
    [(:final fic, update: .completed)] => '${fic.title} is complete',
    _ => '${updates.length} fics updated',
  };

  @override
  Widget build(BuildContext context) {
    final liveUpdates = useValueNotifier(updates);
    useEffect(() {
      scheduleMicrotask(() {
        if (context.mounted) liveUpdates.value = updates;
      });
      return null;
    }, [updates]);

    if (updates.isEmpty) return const SizedBox.shrink();

    final theme = M3ETheme.of(context);
    return Padding(
      padding: const .symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xs),
      child: M3ECard(
        variant: M3ECardVariant.filled,
        color: theme.colorScheme.surfaceContainerHigh,
        padding: EdgeInsets.zero,
        onPressed: () => showM3EModalBottomSheet<void>(
          context: context,
          builder: (_) =>
              FicUpdatesSheet(updates: liveUpdates, onMarkSeen: onMarkSeen, onOpenFic: onOpenFic),
        ),
        child: Row(
          spacing: AppSpacing.md,
          children: [
            Icon(M3EIcons.update, size: AppIconSize.md, color: theme.colorScheme.tertiary),
            Text(
              _text,
              maxLines: 1,
              overflow: .ellipsis,
              style: theme.typeScale.bodyMedium.copyWith(fontWeight: AppWeight.medium),
            ).expanded(),
            Icon(
              M3EIcons.chevron_right,
              size: AppIconSize.md,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ],
        ).paddingSymmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.md),
      ),
    );
  }
}
