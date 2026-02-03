import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

class CustomBottomNav extends HookWidget {
  final int currentIndex;
  final Function(int) onTap;
  final VoidCallback? onAdd;

  const CustomBottomNav({super.key, required this.currentIndex, required this.onTap, this.onAdd});

  @override
  Widget build(BuildContext context) {
    final navItems = [
      _NavItem(Icons.dashboard_rounded, Icons.dashboard_outlined, 'Dashboard'),
      _NavItem(Icons.collections_bookmark_rounded, Icons.collections_bookmark_outlined, 'Library'),
      _NavItem(Icons.settings_rounded, Icons.settings_outlined, 'Settings'),
    ];

    final double borderRadius = 24.0;

    return Padding(
      padding: .fromLTRB(24, 0, 24, MediaQuery.of(context).padding.bottom + 16),
      child: Row(
        mainAxisAlignment: .center,
        children: [
          // Nav Dock
          Flexible(
            child: Container(
              height: 72,
              decoration: BoxDecoration(
                color: context.surface,
                borderRadius: .circular(borderRadius),
                border: Border.all(color: context.outlineVariant.withValues(alpha: 0.5)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.1),
                    blurRadius: 24,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              child: Padding(
                padding: const .all(8),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final itemWidth = constraints.maxWidth / navItems.length;

                    return Stack(
                      clipBehavior: .none,
                      children: [
                        // Animated Indicator
                        AnimatedPositioned(
                          duration: 450.ms,
                          curve: Curves.easeOutBack,
                          left: itemWidth * currentIndex,
                          top: 0,
                          bottom: 0,
                          child: Container(
                            width: itemWidth,
                            decoration: BoxDecoration(
                              color: context.primary,
                              borderRadius: .circular(borderRadius - 8),
                              boxShadow: [
                                BoxShadow(
                                  color: context.primary.withValues(alpha: 0.3),
                                  blurRadius: 12,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                          ),
                        ),
                        // Icons
                        Row(
                          children: navItems.asMap().entries.map((entry) {
                            final index = entry.key;
                            final item = entry.value;
                            final isSelected = currentIndex == index;

                            return Expanded(
                              child: GestureDetector(
                                behavior: .opaque,
                                onTap: () => onTap(index),
                                child: Center(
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
                                              fontSize: 10,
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
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          // Action Dock
          GestureDetector(
            onTap: onAdd,
            child: Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: context.surface,
                borderRadius: .circular(borderRadius),
                border: Border.all(color: context.outlineVariant.withValues(alpha: 0.5)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.1),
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
                          color: context.primary.withValues(alpha: 0.4),
                          blurRadius: 8,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Icon(Icons.add_rounded, color: context.onPrimary, size: 30),
                  ),
                ],
              ),
            ).animate().scale(delay: 400.ms, duration: 400.ms, curve: Curves.easeOutBack),
          ),
        ],
      ),
    ).animate().slideY(begin: 1, end: 0, duration: 800.ms, curve: Curves.easeOutExpo).fadeIn();
  }
}

class _NavItem {
  final IconData activeIcon;
  final IconData inactiveIcon;
  final String label;

  _NavItem(this.activeIcon, this.inactiveIcon, this.label);
}
