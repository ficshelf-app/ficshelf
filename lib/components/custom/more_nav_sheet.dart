import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

class MoreNavSheet extends StatelessWidget {
  final int activeIndex;
  final bool isSettingsSelected;
  final bool isLuckyLoading;
  final VoidCallback onLuckyTap;
  final VoidCallback onMilestonesTap;
  final VoidCallback onSettingsTap;
  final VoidCallback onShelvesTap;
  final VoidCallback onDeletedTap;

  const MoreNavSheet({
    super.key,
    required this.activeIndex,
    required this.isSettingsSelected,
    required this.isLuckyLoading,
    required this.onLuckyTap,
    required this.onMilestonesTap,
    required this.onSettingsTap,
    required this.onShelvesTap,
    required this.onDeletedTap,
  });

  @override
  Widget build(BuildContext context) {
    final items = [
      _MoreNavItem(
        label: 'Shelves',
        subtitle: 'Organize your library',
        icon: Icons.bookmarks_rounded,
        onTap: onShelvesTap,
        isSelected: activeIndex == 5,
      ),
      _MoreNavItem(
        label: 'Milestones',
        subtitle: 'Reading achievements',
        icon: Icons.workspace_premium_rounded,
        onTap: onMilestonesTap,
        isSelected: activeIndex == 4,
      ),
      _MoreNavItem(
        label: 'Deleted',
        subtitle: 'Restore removed fics',
        icon: Icons.delete_sweep_rounded,
        onTap: onDeletedTap,
        isSelected: activeIndex == 3,
      ),
      _MoreNavItem(
        label: 'Feeling Lucky',
        subtitle: 'Open a random unread fic',
        icon: Icons.casino_rounded,
        onTap: onLuckyTap,
        isLoading: isLuckyLoading,
      ),
    ];

    return SafeArea(
      top: false,
      child: Container(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.82),
        decoration: BoxDecoration(
          color: context.surface,
          borderRadius: const .vertical(top: .circular(32)),
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: .min,
            crossAxisAlignment: .stretch,
            children: [
              Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: context.onSurfaceVariant.alphaPercent(24),
                  borderRadius: .circular(999),
                ),
              ).paddingOnly(top: 12).toCenter(),
              Text(
                'More',
                style: context.titleLarge?.copyWith(fontWeight: .w700),
              ).paddingOnly(top: 20, left: 24, right: 24),
              Text(
                'Secondary destinations and account tools',
                style: context.bodyMedium?.copyWith(color: context.onSurfaceVariant),
              ).paddingOnly(top: 4, left: 24, right: 24, bottom: 8),
              Container(
                    decoration: BoxDecoration(
                      color: context.surfaceContainerLow,
                      borderRadius: .circular(16),
                      border: Border.all(color: context.outline.alphaPercent(10)),
                    ),
                    child: Column(
                      children: [
                        LayoutBuilder(
                          builder: (context, constraints) {
                            final crossAxisCount = constraints.maxWidth >= 520 ? 4 : 2;

                            return GridView.builder(
                              shrinkWrap: true,
                              padding: .zero,
                              physics: const NeverScrollableScrollPhysics(),
                              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: crossAxisCount,
                                crossAxisSpacing: 12,
                                mainAxisSpacing: 12,
                                childAspectRatio: 1.05,
                              ),
                              itemCount: items.length,
                              itemBuilder: (context, index) => _MoreNavCard(item: items[index]),
                            );
                          },
                        ),
                        const SizedBox(height: 12),
                        Material(
                          color: isSettingsSelected
                              ? context.primary.alphaPercent(10)
                              : context.surface,
                          borderRadius: .circular(12),
                          clipBehavior: .antiAlias,
                          child: ListTile(
                            contentPadding: const .symmetric(horizontal: 18, vertical: 4),
                            leading: Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: context.primary.alphaPercent(isSettingsSelected ? 18 : 10),
                                shape: .circle,
                              ),
                              child: Icon(
                                Icons.settings_rounded,
                                color: isSettingsSelected
                                    ? context.primary
                                    : context.onSurfaceVariant,
                                size: 22,
                              ).toCenter(),
                            ),
                            title: Text(
                              'Settings',
                              style: context.titleSmall?.copyWith(
                                fontWeight: .w700,
                                color: isSettingsSelected ? context.primary : context.onSurface,
                              ),
                            ),
                            subtitle: Text(
                              'Sync, import, security',
                              style: context.bodySmall?.copyWith(color: context.onSurfaceVariant),
                            ),
                            trailing: Icon(
                              Icons.chevron_right_rounded,
                              color: context.onSurfaceVariant,
                            ),
                            onTap: onSettingsTap,
                          ),
                        ),
                      ],
                    ).paddingAll(12),
                  )
                  .paddingHorizontal(12)
                  .animate()
                  .fadeIn(duration: 280.ms)
                  .slideY(begin: 0.04, curve: Curves.easeOutQuad)
                  .paddingOnly(bottom: 24),
            ],
          ),
        ),
      ),
    );
  }
}

class _MoreNavCard extends StatelessWidget {
  final _MoreNavItem item;

  const _MoreNavCard({required this.item});

  @override
  Widget build(BuildContext context) {
    final highlightColor = item.isSelected ? context.primary : context.onSurfaceVariant;

    return Material(
      color: item.isSelected ? context.primary.alphaPercent(10) : context.surface,
      borderRadius: .circular(16),
      clipBehavior: .antiAlias,
      child: InkWell(
        onTap: item.onTap,
        child: Column(
          crossAxisAlignment: .start,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(color: highlightColor.alphaPercent(10), shape: .circle),
              child: item.isLoading
                  ? SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2, color: highlightColor),
                    ).toCenter()
                  : Icon(item.icon, color: highlightColor, size: 24).toCenter(),
            ),
            const Spacer(),
            Text(
              item.label,
              style: context.titleMedium?.copyWith(
                fontWeight: .w700,
                color: item.isSelected ? context.primary : context.onSurface,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              item.subtitle,
              style: context.bodySmall?.copyWith(color: context.onSurfaceVariant),
              maxLines: 2,
              overflow: .ellipsis,
            ),
          ],
        ).paddingAll(18),
      ),
    );
  }
}

class _MoreNavItem {
  final String label;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;
  final bool isLoading;
  final bool isSelected;

  const _MoreNavItem({
    required this.label,
    required this.subtitle,
    required this.icon,
    required this.onTap,
    this.isLoading = false,
    this.isSelected = false,
  });
}
