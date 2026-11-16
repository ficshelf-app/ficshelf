import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/database/refresh_dao.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/widgets/domain/fic_cover.dart';
import 'package:ficshelf/core/widgets/domain/refresh_update_badge.dart';
import 'package:ficshelf/core/widgets/sheet_chrome.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class FicUpdatesSheet extends HookWidget {
  const new({required this.updates, required this.onMarkSeen, required this.onOpenFic, super.key});
  final ValueNotifier<List<UnseenUpdateFic>> updates;
  final Future<void> Function(Iterable<String> ficIds) onMarkSeen;
  final void Function(String ficId) onOpenFic;

  @override
  Widget build(BuildContext context) {
    final items = useValueListenable(updates);

    useEffect(() {
      if (items.isEmpty) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (context.mounted && ModalRoute.of(context)?.isCurrent == true) {
            Navigator.of(context).pop();
          }
        });
      }
      return null;
    }, [items.isEmpty]);

    return Column(
      mainAxisSize: .min,
      crossAxisAlignment: .stretch,
      children: [
        SheetTitle(
          'Updates',
          trailing: M3EButton(
            style: M3EButtonStyle.text,
            size: M3EButtonSize.xs,
            onPressed: () => onMarkSeen([for (final (:fic, update: _) in items) fic.id]),
            child: const Text('Mark all seen'),
          ),
        ),
        Flexible(
          child: ListView(
            shrinkWrap: true,
            padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom + AppSpacing.md),
            children: [
              for (final item in items)
                _UpdateRow(
                  item: item,
                  onTap: () {
                    Navigator.of(context).pop();
                    onOpenFic(item.fic.id);
                  },
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _UpdateRow extends StatelessWidget {
  const new({required this.item, required this.onTap});
  final UnseenUpdateFic item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = M3ETheme.of(context);
    return InkWell(
      onTap: onTap,
      child: Row(
        spacing: AppSpacing.md,
        children: [
          FicCover(fic: item.fic, width: 40),
          Column(
            crossAxisAlignment: .start,
            mainAxisSize: .min,
            children: [
              Text(
                item.fic.title,
                maxLines: 1,
                overflow: .ellipsis,
                style: theme.typeScale.titleSmall.copyWith(fontWeight: .w700),
              ),
              Text(
                item.fic.author,
                maxLines: 1,
                overflow: .ellipsis,
                style: theme.typeScale.bodySmall.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ).expanded(),
          RefreshUpdateBadge(item.update),
        ],
      ).paddingSymmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.xs),
    );
  }
}
