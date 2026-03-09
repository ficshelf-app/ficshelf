import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:flutter/material.dart';

class MoreNavSheet extends StatelessWidget {
  final bool isSettingsSelected;
  final bool isLuckyLoading;
  final VoidCallback onLuckyTap;
  final VoidCallback onMilestonesTap;
  final VoidCallback onSettingsTap;
  final VoidCallback onShelvesTap;
  final VoidCallback onDeletedTap;

  const MoreNavSheet({
    super.key,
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
        label: 'Lucky',
        subtitle: 'Open a random unread fic',
        icon: Icons.casino_rounded,
        onTap: onLuckyTap,
        isLoading: isLuckyLoading,
      ),
      _MoreNavItem(
        label: 'Milestones',
        subtitle: 'Reading achievements',
        icon: Icons.workspace_premium_rounded,
        onTap: onMilestonesTap,
      ),
      _MoreNavItem(
        label: 'Shelves',
        subtitle: 'Organize your library',
        icon: Icons.bookmarks_rounded,
        onTap: onShelvesTap,
      ),
      _MoreNavItem(
        label: 'Deleted',
        subtitle: 'Restore removed fics',
        icon: Icons.delete_sweep_rounded,
        onTap: onDeletedTap,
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
              ).paddingOnly(top: 4, left: 24, right: 24, bottom: 20),
              LayoutBuilder(
                builder: (context, constraints) {
                  final crossAxisCount = constraints.maxWidth >= 520 ? 4 : 2;

                  return GridView.builder(
                    shrinkWrap: true,
                    padding: const .fromLTRB(24, 0, 24, 24),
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
              Material(
                color: isSettingsSelected
                    ? context.primary.alphaPercent(10)
                    : context.surfaceContainerLow,
                borderRadius: .circular(22),
                clipBehavior: .antiAlias,
                child: ListTile(
                  contentPadding: const .symmetric(horizontal: 18, vertical: 2),
                  leading: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: context.primary.alphaPercent(isSettingsSelected ? 18 : 10),
                      shape: .circle,
                    ),
                    child: Icon(
                      Icons.settings_rounded,
                      color: context.primary,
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
                  trailing: Icon(Icons.chevron_right_rounded, color: context.onSurfaceVariant),
                  onTap: onSettingsTap,
                ),
              ).paddingLTRB(24, 0, 24, 24),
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
    final highlightColor = context.onSurfaceVariant;

    return Material(
      color: context.surfaceContainerLow,
      borderRadius: .circular(24),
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
              style: context.titleMedium?.copyWith(fontWeight: .w700, color: context.onSurface),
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

  const _MoreNavItem({
    required this.label,
    required this.subtitle,
    required this.icon,
    required this.onTap,
    this.isLoading = false,
  });
}
