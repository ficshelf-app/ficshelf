import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

/// Sheet title with an optional leading icon and trailing status or action.
class SheetTitle extends StatelessWidget {
  const new(this.title, {super.key, this.leading, this.trailing});
  final String title;
  final Widget? leading;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = M3ETheme.of(context);

    return Row(
      spacing: AppSpacing.md,
      children: [
        ?leading,
        Expanded(
          child: Text(
            title,
            style: theme.typeScale.titleLarge.copyWith(
              fontWeight: AppWeight.bold,
              color: theme.colorScheme.onSurface,
            ),
          ),
        ),
        ?trailing,
      ],
    ).paddingLTRB(AppSpacing.lg, AppSpacing.xs, AppSpacing.lg, AppSpacing.md);
  }
}

/// Title, scrolling body and primary-action footer shared by the picker sheets.
class SheetScaffold extends StatelessWidget {
  const new({
    required this.title,
    required this.children,
    required this.primary,
    super.key,
    this.titleTrailing,
    this.spacing = AppSpacing.lg,
  });
  final String title;
  final List<Widget> children;
  final Widget primary;
  final Widget? titleTrailing;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: .min,
      crossAxisAlignment: .stretch,
      children: [
        SheetTitle(title, trailing: titleTrailing),
        Flexible(
          child: SingleChildScrollView(
            padding: const .only(bottom: AppSpacing.lg),
            child: Column(crossAxisAlignment: .stretch, spacing: spacing, children: children),
          ),
        ),
        SheetActionBar(primary: primary),
      ],
    );
  }
}

/// Divider-topped footer: one optional quiet action on the left, the primary
/// action on the right.
class SheetActionBar extends StatelessWidget {
  const new({required this.primary, super.key, this.secondary});
  final Widget primary;
  final Widget? secondary;

  @override
  Widget build(BuildContext context) {
    final scheme = M3ETheme.of(context).colorScheme;

    return Container(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: scheme.outlineVariant.alphaPercent(20))),
      ),
      padding: EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        MediaQuery.paddingOf(context).bottom + AppSpacing.sm,
      ),
      child: Row(children: [?secondary, const Spacer(), primary]),
    );
  }
}
