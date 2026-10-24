import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class AppSectionHeader extends StatelessWidget {
  const new({required this.title, super.key, this.action});
  final String title;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = M3ETheme.of(context);

    return Row(
      mainAxisAlignment: .spaceBetween,
      children: [
        Text(
          title,
          style: theme.typeScale.titleMedium.copyWith(
            fontWeight: .bold,
            color: theme.colorScheme.onSurface,
          ),
        ).expanded(),
        ?action,
      ],
    ).paddingLTRB(AppSpacing.lg, AppSpacing.sm, AppSpacing.sm, AppSpacing.sm);
  }
}
