import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/widgets/app_section.dart';
import 'package:ficshelf/core/widgets/app_section_header.dart';
import 'package:ficshelf/features/dashboard/widgets/quick_update_section.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class DashboardQuickUpdateCarousel extends StatelessWidget {
  const new({required this.currentlyReading, required this.onViewAll, super.key});
  final List<Fic> currentlyReading;
  final VoidCallback? onViewAll;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 350),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, animation) {
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, -0.08),
              end: Offset.zero,
            ).animate(animation),
            child: SizeTransition(
              sizeFactor: animation,
              alignment: Alignment.topCenter,
              child: child,
            ),
          ),
        );
      },
      child: currentlyReading.isNotEmpty
          ? AppSection(
              key: const ValueKey('quick-update-visible'),
              header: AppSectionHeader(
                title: 'Currently Reading',
                action: currentlyReading.length <= 5
                    ? null
                    : M3EChip(
                        type: .filter,
                        elevated: true,
                        label: 'View All',
                        onPressed: onViewAll,
                      ),
              ),
              child: SizedBox(
                height: 174,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final extent =
                        constraints.maxWidth -
                        (currentlyReading.length > 1 ? AppSpacing.xl : AppSpacing.sm);
                    return CarouselView(
                      itemExtent: extent,
                      shrinkExtent: extent,
                      itemSnapping: true,
                      enableSplash: false,
                      elevation: 0,
                      backgroundColor: Colors.transparent,
                      shape: RoundedRectangleBorder(borderRadius: .circular(AppRadius.lg)),
                      padding: .zero,
                      children: [
                        for (final fic in currentlyReading.take(5))
                          QuickUpdateSection(
                            key: ValueKey(fic.id),
                            fic: fic,
                          ).paddingVertical(AppSpacing.xs),
                      ],
                    ).paddingHorizontal(AppSpacing.xs);
                  },
                ),
              ),
            )
          : const SizedBox(key: ValueKey('quick-update-hidden')),
    );
  }
}
