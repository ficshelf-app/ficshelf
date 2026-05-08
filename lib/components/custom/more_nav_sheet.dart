import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/components/custom/custom_filter_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:widgetbook_annotation/widgetbook_annotation.dart' as widgetbook;

class MoreNavSheet extends StatelessWidget {
  final int activeIndex;
  final bool isSettingsSelected;
  final bool isLuckyLoading;
  final VoidCallback onLuckyTap;
  final VoidCallback onMilestonesTap;
  final VoidCallback onSettingsTap;
  final VoidCallback onShelvesTap;
  final VoidCallback onTrashTap;

  const MoreNavSheet({
    super.key,
    required this.activeIndex,
    required this.isSettingsSelected,
    required this.isLuckyLoading,
    required this.onLuckyTap,
    required this.onMilestonesTap,
    required this.onSettingsTap,
    required this.onShelvesTap,
    required this.onTrashTap,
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
        label: 'Trash',
        subtitle: 'Restore removed fics',
        icon: Icons.delete_sweep_rounded,
        onTap: onTrashTap,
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

    return CustomFilterSheet(
      maxHeight: context.height * 0.82,
      horizontalPadding: 12,
      child: SingleChildScrollView(
        child: Column(
          children: [
            LayoutBuilder(
              builder: (context, constraints) {
                final crossAxisCount = constraints.maxWidth >= 520 ? 4 : 2;
                final childAspectRatio = crossAxisCount == 4 ? 1.28 : 1.14;

                return GridView.builder(
                  shrinkWrap: true,
                  padding: .zero,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: crossAxisCount,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    childAspectRatio: childAspectRatio,
                  ),
                  itemCount: items.length,
                  itemBuilder: (context, index) => _MoreNavCard(item: items[index]),
                );
              },
            ),
            const SizedBox(height: 10),
            Material(
              color: isSettingsSelected
                  ? context.primary.alphaPercent(10)
                  : context.surfaceContainerLow,
              borderRadius: .circular(12),
              clipBehavior: .antiAlias,
              child: ListTile(
                dense: true,
                minTileHeight: 64,
                visualDensity: .compact,
                contentPadding: const .symmetric(horizontal: 16),
                leading: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: context.primary.alphaPercent(isSettingsSelected ? 18 : 10),
                    shape: .circle,
                  ),
                  child: Icon(
                    Icons.settings_rounded,
                    color: isSettingsSelected ? context.primary : context.onSurfaceVariant,
                    size: 20,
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
                trailing: Icon(Icons.chevron_right_rounded, color: context.onSurfaceVariant),
                onTap: onSettingsTap,
              ),
            ),
          ],
        ).paddingHorizontal(10),
      ).animate().fadeIn(duration: 280.ms).slideY(begin: 0.04, curve: Curves.easeOutQuad),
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
      color: item.isSelected ? context.primary.alphaPercent(10) : context.surfaceContainerLow,
      borderRadius: .circular(16),
      clipBehavior: .antiAlias,
      child: InkWell(
        onTap: item.onTap,
        child: Column(
          crossAxisAlignment: .start,
          mainAxisAlignment: .start,
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(color: highlightColor.alphaPercent(10), shape: .circle),
              child: item.isLoading
                  ? SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: highlightColor),
                    ).toCenter()
                  : Icon(item.icon, color: highlightColor, size: 22).toCenter(),
            ),
            const SizedBox(height: 12),
            Text(
              item.label,
              style: context.titleMedium?.copyWith(
                fontWeight: .w700,
                color: item.isSelected ? context.primary : context.onSurface,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              item.subtitle,
              style: context.bodySmall?.copyWith(color: context.onSurfaceVariant),
              maxLines: 2,
              overflow: .ellipsis,
            ),
          ],
        ).paddingAll(16),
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

@widgetbook.UseCase(name: 'Default', type: MoreNavSheet)
Widget buildMoreNavSheetUseCase(BuildContext context) {
  return MoreNavSheet(
    activeIndex: 0,
    isSettingsSelected: false,
    isLuckyLoading: false,
    onLuckyTap: () {},
    onMilestonesTap: () {},
    onSettingsTap: () {},
    onShelvesTap: () {},
    onTrashTap: () {},
  );
}

@widgetbook.UseCase(name: 'Settings Selected', type: MoreNavSheet)
Widget buildMoreNavSheetSettingsSelectedUseCase(BuildContext context) {
  return MoreNavSheet(
    activeIndex: 10, // Something else
    isSettingsSelected: true,
    isLuckyLoading: false,
    onLuckyTap: () {},
    onMilestonesTap: () {},
    onSettingsTap: () {},
    onShelvesTap: () {},
    onTrashTap: () {},
  );
}

@widgetbook.UseCase(name: 'Lucky Loading', type: MoreNavSheet)
Widget buildMoreNavSheetLuckyLoadingUseCase(BuildContext context) {
  return MoreNavSheet(
    activeIndex: 0,
    isSettingsSelected: false,
    isLuckyLoading: true,
    onLuckyTap: () {},
    onMilestonesTap: () {},
    onSettingsTap: () {},
    onShelvesTap: () {},
    onTrashTap: () {},
  );
}
