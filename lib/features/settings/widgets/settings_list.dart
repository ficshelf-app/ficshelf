import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/widgets/app_section.dart';
import 'package:ficshelf/core/widgets/app_section_header.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class SettingsRow {
  const new({
    required this.icon,
    required this.headline,
    required this.supportingText,
    required this.onTap,
    this.trailing,
    this.enabled = true,
  });
  final IconData icon;
  final String headline;
  final String supportingText;
  final VoidCallback onTap;
  final Widget? trailing;
  final bool enabled;
}

class SettingsList extends StatelessWidget {
  const new({required this.title, required this.rows, super.key, this.status});
  final String title;
  final List<SettingsRow> rows;
  final Widget? status;

  @override
  Widget build(BuildContext context) {
    final list = M3EList(
      margin: const .symmetric(horizontal: AppSpacing.sm),
      color: M3ETheme.of(context).colorScheme.surfaceContainerLow,
      itemCount: rows.length,
      onTap: (index) => rows[index].onTap(),
      itemBuilder: (context, index) {
        final row = rows[index];
        return M3EListItem(
          leading: Icon(row.icon),
          headline: row.headline,
          supportingText: row.supportingText,
          trailing: row.trailing ?? const Icon(M3EIcons.chevron_right, size: AppIconSize.md),
          enabled: row.enabled,
        );
      },
    );
    return AppSection(
      header: AppSectionHeader(title: title),
      child: switch (status) {
        final status? => Column(crossAxisAlignment: .stretch, children: [status, list]),
        null => list,
      },
    );
  }
}
