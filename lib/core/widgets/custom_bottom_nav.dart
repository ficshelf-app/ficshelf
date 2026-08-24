import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_animate/flutter_animate.dart';

class CustomBottomNav extends StatelessWidget {
  final int currentIndex;
  final Function(int) onTap;
  final VoidCallback? onAdd;
  final VoidCallback? onMoreTap;

  const CustomBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
    this.onAdd,
    this.onMoreTap,
  });

  @override
  Widget build(BuildContext context) {
    final navItems = [
      _NavItem(Icons.dashboard_rounded, Icons.dashboard_outlined, 'Dashboard'),
      _NavItem(Icons.collections_bookmark_rounded, Icons.collections_bookmark_outlined, 'Library'),
      _NavItem(Icons.grid_view_rounded, Icons.grid_view_outlined, 'More'),
    ];
    final selectedIndex = currentIndex <= 1 ? currentIndex : 2;

    final double borderRadius = AppRadius.xl;

    return Row(
          mainAxisAlignment: .center,
          children: [
            Flexible(
              child: Container(
                height: 72,
                decoration: BoxDecoration(
                  color: context.surface,
                  borderRadius: .circular(borderRadius),
                  border: Border.all(color: context.outlineVariant.alphaPercent(50)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.alphaPercent(10),
                      blurRadius: 24,
                      offset: const Offset(0, 12),
                    ),
                  ],
                ),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final itemWidth = constraints.maxWidth / navItems.length;

                    return Stack(
                      clipBehavior: .none,
                      children: [
                        AnimatedPositioned(
                          duration: 450.ms,
                          curve: Curves.easeOutBack,
                          left: itemWidth * selectedIndex,
                          top: 0,
                          bottom: 0,
                          child: Container(
                            width: itemWidth,
                            decoration: BoxDecoration(
                              color: context.primary,
                              borderRadius: .circular(borderRadius - 8),
                              boxShadow: [
                                BoxShadow(
                                  color: context.primary.alphaPercent(30),
                                  blurRadius: 12,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                          ),
                        ),
                        Row(
                          children: navItems.asMap().entries.map((entry) {
                            final index = entry.key;
                            final item = entry.value;
                            final isSelected = selectedIndex == index;
                            final action = index == navItems.length - 1
                                ? onMoreTap
                                : () => onTap(index);

                            return Material(
                              color: Colors.transparent,
                              child: InkWell(
                                onTap: action,
                                borderRadius: .circular(borderRadius - 8),
                                child: Column(
                                  mainAxisAlignment: .center,
                                  children: [
                                    Icon(
                                          isSelected ? item.activeIcon : item.inactiveIcon,
                                          color: isSelected
                                              ? context.onPrimary
                                              : context.onSurfaceVariant,
                                          size: 24,
                                        )
                                        .animate(target: isSelected ? 1 : 0)
                                        .scale(
                                          begin: const Offset(1, 1),
                                          end: const Offset(1.1, 1.1),
                                          duration: 300.ms,
                                          curve: Curves.easeOutBack,
                                        ),
                                    const SizedBox(height: 2),
                                    Text(
                                          item.label,
                                          style: context.labelSmall?.copyWith(
                                            color: isSelected
                                                ? context.onPrimary
                                                : context.onSurfaceVariant,
                                            fontSize: AppTypeScale.caption,
                                            fontWeight: isSelected ? .w700 : .w500,
                                          ),
                                        )
                                        .animate(target: isSelected ? 1 : 0)
                                        .scale(
                                          begin: const Offset(1, 1),
                                          end: const Offset(1.05, 1.05),
                                          duration: 300.ms,
                                        ),
                                  ],
                                ).toCenter(),
                              ),
                            ).expanded();
                          }).toList(),
                        ),
                      ],
                    );
                  },
                ).paddingAll(8),
              ),
            ),
            const SizedBox(width: 12),
            Container(
                  key: const Key("add-fab"),
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: context.surface,
                    borderRadius: .circular(borderRadius),
                    border: Border.all(color: context.outlineVariant.alphaPercent(50)),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.alphaPercent(10),
                        blurRadius: 24,
                        offset: const Offset(0, 12),
                      ),
                    ],
                  ),
                  child: Stack(
                    alignment: .center,
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: context.primary,
                          borderRadius: .circular(borderRadius - 8),
                          boxShadow: [
                            BoxShadow(
                              color: context.primary.alphaPercent(40),
                              blurRadius: 8,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Icon(Icons.add_rounded, color: context.onPrimary, size: 30),
                      ),
                    ],
                  ),
                )
                .animate()
                .scale(delay: 400.ms, duration: 400.ms, curve: Curves.easeOutBack)
                .onTap(onAdd ?? () {}),
          ],
        )
        .paddingLTRB(
          AppSpacing.xl,
          0,
          AppSpacing.xl,
          MediaQuery.of(context).padding.bottom + AppSpacing.md,
        )
        .animate()
        .slideY(begin: 1, end: 0, duration: 800.ms, curve: Curves.easeOutExpo)
        .fadeIn();
  }
}

class _NavItem {
  final IconData activeIcon;
  final IconData inactiveIcon;
  final String label;

  _NavItem(this.activeIcon, this.inactiveIcon, this.label);
}
