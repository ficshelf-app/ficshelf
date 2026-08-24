import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/widgets/fields/single_select_button.dart';
import 'package:ficshelf/features/dashboard/widgets/discovery_list.dart';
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
    return Column(
      children: [
        SingleSelectButton(
          label: "Discovery Category",
          selected: category,
          options: const {"latest": "Just Added", "finished": "Recently Finished"},
          onChanged: onCategoryChanged,
          showLabel: false,
        ).paddingHorizontal(AppSpacing.sm),
        const SizedBox(height: AppSpacing.sm),
        DiscoveryList(fics: fics, isLoading: isLoading, onSeeAll: onSeeAll),
      ],
    );
  }
}
