// PROTOTYPE: wide-window (≥840dp) page layouts, built only from existing widgets.
import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/widgets/app_section.dart';
import 'package:ficshelf/core/widgets/app_section_header.dart';
import 'package:ficshelf/core/widgets/app_state_view.dart';
import 'package:ficshelf/features/dashboard/widgets/discovery_section.dart';
import 'package:ficshelf/features/dashboard/widgets/quick_update_section.dart';
import 'package:ficshelf/features/details/details_screen.dart';
import 'package:ficshelf/features/settings/widgets/settings_account_hero.dart';
import 'package:ficshelf/features/settings/widgets/settings_danger_zone_section.dart';
import 'package:ficshelf/features/settings/widgets/settings_data_section.dart';
import 'package:ficshelf/features/settings/widgets/settings_integrations_section.dart';
import 'package:ficshelf/features/settings/widgets/settings_security_section.dart';
import 'package:ficshelf/prototype/responsive/responsive.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

// ── Dashboard ──────────────────────────────────────────────────────────────

/// Reading / statistics / discovery as independent columns (statistics joins reading below 1200dp).
class DashboardColumns extends StatelessWidget {
  const new({required this.banners, required this.reading, required this.stats, super.key});
  final List<Widget> banners;
  final List<Fic> reading;
  final Widget stats;

  @override
  Widget build(BuildContext context) {
    final large = windowClassOf(context) == .large;
    final readingColumn = AppSection(
      header: const AppSectionHeader(title: 'Currently reading'),
      child: Column(
        spacing: AppSpacing.sm,
        children: [
          for (final fic in reading.take(5))
            SizedBox(
              height: 166,
              child: QuickUpdateSection(key: ValueKey(fic.id), fic: fic),
            ),
        ],
      ).paddingSymmetric(horizontal: AppSpacing.sm),
    );
    const discovery = AppSection(
      header: AppSectionHeader(title: 'Discovery'),
      child: DiscoverySection(),
    );
    Widget scroll(List<Widget> children) => SingleChildScrollView(
      padding: .only(bottom: AppChrome.shellScrollClearance(context)),
      child: Column(crossAxisAlignment: .stretch, children: children),
    );

    return Column(
      children: [
        ...banners,
        Expanded(
          child: Row(
            crossAxisAlignment: .start,
            children: [
              Expanded(child: scroll([readingColumn, if (!large) stats])),
              if (large) Expanded(child: scroll([stats])),
              Expanded(child: scroll([discovery])),
            ],
          ),
        ),
      ],
    );
  }
}

// ── Library ────────────────────────────────────────────────────────────────

/// List pane on the left, the selected fic's Details on the right.
class LibraryListDetail extends HookWidget {
  const new({required this.list, super.key});
  final Widget list;

  @override
  Widget build(BuildContext context) {
    final selected = useState<String?>(null);
    final scheme = M3ETheme.of(context).colorScheme;
    return Row(
      children: [
        SizedBox(
          width: windowClassOf(context) == .large ? 480 : 400,
          child: FicPaneScope(onSelect: (id) => selected.value = id, child: list),
        ),
        Expanded(
          child: ClipRRect(
            borderRadius: const .only(topLeft: .circular(AppRadius.xl)),
            child: ColoredBox(
              color: scheme.surfaceContainerLow,
              child: switch (selected.value) {
                final id? => DetailsScreen(key: ValueKey(id), ficId: id),
                null => const AppStateView(
                  icon: M3EIcons.menu_book,
                  title: 'Pick a fic',
                  message: 'Select a fic from the list to see its details here.',
                ),
              },
            ),
          ),
        ),
      ],
    );
  }
}

// ── Settings ───────────────────────────────────────────────────────────────

/// Sections flow into two columns (placeholder; Settings needs its own design pass).
class SettingsTwoColumn extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: .only(bottom: AppChrome.shellScrollClearance(context)),
      child: Row(
        crossAxisAlignment: .start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: .stretch,
              spacing: AppSpacing.md,
              children: [
                const SettingsAccountHero().paddingSymmetric(horizontal: AppSpacing.sm),
                const SettingsIntegrationsSection(),
                const SettingsSecuritySection(),
              ],
            ),
          ),
          const Expanded(
            child: Column(
              crossAxisAlignment: .stretch,
              spacing: AppSpacing.md,
              children: [SettingsDataSection(), SettingsDangerZoneSection()],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Shelves ────────────────────────────────────────────────────────────────

/// Shelf cards flow into as many ~520dp columns as fit.
class ShelvesWrapGrid extends StatelessWidget {
  const new({required this.children, super.key});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = AppSpacing.md;
        final available = constraints.maxWidth - AppSpacing.sm * 2;
        final columns = (available / 520).ceil().clamp(1, 4);
        final width = (available - gap * (columns - 1)) / columns;
        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.sm,
            AppSpacing.sm,
            AppSpacing.sm,
            AppChrome.shellScrollClearance(context),
          ),
          child: Wrap(
            spacing: gap,
            runSpacing: gap,
            children: [for (final child in children) SizedBox(width: width, child: child)],
          ),
        );
      },
    );
  }
}
