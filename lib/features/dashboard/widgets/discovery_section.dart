import 'package:auto_route/auto_route.dart';
import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/model/read_status.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/utils/user_message.dart';
import 'package:ficshelf/core/widgets/app_section.dart';
import 'package:ficshelf/core/widgets/app_section_header.dart';
import 'package:ficshelf/core/widgets/app_state_view.dart';
import 'package:ficshelf/features/dashboard/use_discovery.dart';
import 'package:ficshelf/features/dashboard/widgets/discovery_list.dart';
import 'package:ficshelf/router.gr.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class DiscoverySection extends HookWidget {
  const new({super.key, this.split = false});

  final bool split;

  @override
  Widget build(BuildContext context) {
    const options = {'latest': 'Just added', 'finished': 'Recently finished'};
    final category = useState(options.keys.first);

    final discovery = useDiscovery();
    final errorView = discovery.error == null
        ? null
        : AppStateView.error(
            title: "Couldn't load these fics",
            message: userMessage(discovery.error),
            onRetry: discovery.onRetry,
            compact: true,
          ).paddingSymmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.xl);

    Widget list({required bool finished}) => DiscoveryList(
      fics: finished ? discovery.finished : discovery.latest,
      isLoading: discovery.isLoading,
      onSeeAll: () => context.router.navigate(
        LibraryRoute(status: finished ? ReadStatus.finished.value : ReadStatus.unread.value),
      ),
    );

    if (split) {
      if (errorView != null) {
        return AppSection(
          header: const AppSectionHeader(title: 'Discovery'),
          child: errorView,
        );
      }
      return Column(
        crossAxisAlignment: .stretch,
        spacing: AppSpacing.md,
        children: [
          for (final MapEntry(:key, :value) in options.entries)
            AppSection(
              header: AppSectionHeader(title: value),
              child: list(finished: key == 'finished'),
            ),
        ],
      );
    }

    return Column(
      children: [
        Align(
          alignment: .centerLeft,
          child: M3EButtonGroup(
            actions: [
              for (final e in options.entries)
                M3EButtonGroupAction(
                  label: Text(e.value, style: M3ETheme.of(context).typeScale.bodyMedium),
                ),
            ],
            selectedIndex: options.keys.toList().indexOf(category.value),
            onSelectedIndexChanged: (index) {
              if (index != null) category.value = options.keys.elementAt(index);
            },
            type: .connected,
            size: M3EButtonSize.xs,
          ).paddingHorizontal(AppSpacing.sm),
        ),
        const SizedBox(height: AppSpacing.sm),
        errorView ?? list(finished: category.value == 'finished'),
      ],
    );
  }
}
