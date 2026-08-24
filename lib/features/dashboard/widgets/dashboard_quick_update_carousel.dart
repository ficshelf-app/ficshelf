import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/widgets/app_section.dart';
import 'package:ficshelf/core/widgets/app_section_header.dart';
import 'package:ficshelf/features/dashboard/widgets/quick_update_section.dart';
import 'package:material_ui/material_ui.dart';

class DashboardQuickUpdateCarousel extends StatelessWidget {
  final List<Fic> currentlyReading;
  final VoidCallback? onViewAll;

  const DashboardQuickUpdateCarousel({
    super.key,
    required this.currentlyReading,
    required this.onViewAll,
  });

  @override
  Widget build(BuildContext context) {
    final readingTone = context.semanticColors.reading;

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
                title: "Quick Update",
                subtitle: "Continue where you left off",
                action: currentlyReading.length <= 5
                    ? null
                    : ActionChip(
                        padding: const .symmetric(
                          horizontal: AppSpacing.sm,
                          vertical: AppSpacing.xs,
                        ),
                        materialTapTargetSize: .shrinkWrap,
                        label: Text(
                          "View All",
                          style: TextStyle(
                            fontSize: AppTypeScale.compact,
                            color: readingTone.color,
                          ),
                        ),
                        onPressed: onViewAll,
                        visualDensity: .compact,
                        side: .none,
                        backgroundColor: context.surface.alphaPercent(59),
                      ),
              ),
              child: SizedBox(
                height: 156,
                child: LayoutBuilder(
                  builder: (context, constraints) => CarouselView(
                    itemExtent: currentlyReading.length > 1
                        ? constraints.maxWidth - 20
                        : constraints.maxWidth - 8,
                    shrinkExtent: currentlyReading.length > 1
                        ? constraints.maxWidth - 20
                        : constraints.maxWidth - 8,
                    itemSnapping: true,
                    enableSplash: false,
                    elevation: 0,
                    backgroundColor: Colors.transparent,
                    shape: RoundedRectangleBorder(borderRadius: .circular(AppRadius.lg)),
                    padding: const .all(0),
                    children: [
                      for (final fic in currentlyReading.take(5))
                        QuickUpdateSection(
                          key: ValueKey(fic.id),
                          fic: fic,
                          flat: true,
                        ).paddingVertical(AppSpacing.xs),
                    ],
                  ).paddingHorizontal(AppSpacing.xs),
                ),
              ),
            )
          : const SizedBox(key: ValueKey('quick-update-hidden')),
    );
  }
}
