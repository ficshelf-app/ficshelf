import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/features/dashboard/widgets/discovery_list.dart';
import 'package:material_3_expressive/components/buttons/enums/m3e_button_enums.dart';
import 'package:material_3_expressive/components/toggle_button_group/models/m3e_button_group_action.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class DiscoverySection extends StatelessWidget {
  final String category;
  final List<Fic> fics;
  final bool isLoading;
  final ValueChanged<String?> onCategoryChanged;
  final VoidCallback? onSeeAll;

  const DiscoverySection({
    super.key,
    required this.category,
    required this.fics,
    required this.isLoading,
    required this.onCategoryChanged,
    this.onSeeAll,
  });

  @override
  Widget build(BuildContext context) {
    final options = const {"latest": "Just Added", "finished": "Recently Finished"};
    final selected = category;

    return Column(
      children: [
        Align(
          alignment: .centerLeft,
          child: M3EButtonGroup(
            spacing: 4,
            actions: [
              for (final e in options.entries)
                M3EButtonGroupAction(
                  label: Text(e.value),
                  icon: Icon(
                    e.key == 'latest' ? M3EIcons.schedule_rounded : M3EIcons.task_alt_rounded,
                  ),
                ),
            ],
            selectedIndex: options.keys.toList().indexOf(selected),
            onSelectedIndexChanged: (index) {
              if (index != null) {
                onCategoryChanged(options.keys.elementAt(index));
              }
            },
            size: M3EButtonSize.custom(height: 34, hPadding: 10),
          ).paddingHorizontal(AppSpacing.sm),
        ),
        const SizedBox(height: AppSpacing.sm),
        DiscoveryList(fics: fics, isLoading: isLoading, onSeeAll: onSeeAll),
      ],
    );
  }
}
