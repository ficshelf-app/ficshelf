---
name: FicShelf
description: Offline-first fanfiction tracker and personal archive organizer
colors:
  primary: "#00306B"
  secondary: "#535f70"
  tertiary: "#6c5778"
  surface: "#fdf8fd"
  surface-container-low: "#f7f2f7"
  surface-container: "#f1edf1"
  surface-container-high: "#ebe7ec"
  error: "#ba1a1a"
typography:
  headline:
    fontFamily: "Roboto, sans-serif"
    fontSize: "24px"
    fontWeight: 600
  title:
    fontFamily: "Roboto, sans-serif"
    fontSize: "16px"
    fontWeight: 600
  body:
    fontFamily: "Roboto, sans-serif"
    fontSize: "14px"
    fontWeight: 400
rounded:
  xs: "4px"
  sm: "8px"
  md: "12px"
  lg: "16px"
  xl: "28px"
spacing:
  xs: "4px"
  sm: "8px"
  md: "12px"
  lg: "16px"
  xl: "24px"
---

## Overview
FicShelf's visual design is rooted in the Material 3 Expressive design system. It blends the focused utility of a reader tool with high tactile expressiveness: rounded grouped surfaces, spring physics for switches and interactive states, clear semantic status badges, and generous touch ergonomics.

## Colors
- **Seed Palette:** Primary seed `#00306B` (deep scholarly navy).
- **Surface Roles:** Extensive use of Material 3 `surfaceContainerLowest`, `surfaceContainerLow`, `surfaceContainer`, `surfaceContainerHigh`, and `surfaceContainerHighest` to convey visual depth without hard drop shadows.
- **Semantic Roles:**
  - `success`: Configured / connected integrations and successful operations.
  - `warning`: Offline alerts and unsynced state notices.
  - `error`: Destructive zones and critical deletion confirmations.
- **Transparency Convention:** Strictly use `.alphaPercent(...)` for alpha channel manipulation.

## Typography
Material 3 Expressive typeScale (`M3ETheme.of(context).typeScale`):
- `headlineLarge` / `headlineMedium` for screen heroes.
- `titleMedium` / `titleSmall` with `FontWeight.w600` for list headlines and card titles.
- `bodyMedium` / `bodySmall` for descriptions and supporting text.
- `labelSmall` for tags, badges, and metadata chips.

## Layout
- Mobile-first adaptive layout with standard content insets (`AppSpacing.md` / `AppSpacing.lg`).
- Grouped list paradigm: Inset container lists with rounded corner groups (`M3EList`), separated by section headers (`AppSectionHeader`).
- Safe areas and bottom bar padding accounted for with generous scroll clearance.

## Elevation & Depth
- Tonal elevation hierarchy governed by `surfaceContainer` colors instead of arbitrary box-shadows.
- Cards utilize `M3ECardVariant.filled` or `M3ECardVariant.outlined` for clear boundary definition.

## Shapes
- Outer list containers and hero cards use large rounded corners (`AppRadius.lg` = 16dp or `AppRadius.xl` = 28dp).
- Inner items in grouped lists have subtle corner joins (`innerRadius` = 4dp) with 2dp gaps.
- Buttons, chips, and switches follow expressive pill/stadium shapes.

## Components
- **M3EAppBar.top**: Primary screen app bar with drawer trigger and title.
- **M3ECard**: Used for top hero identity cards and danger zone containers.
- **M3EList & M3EListItem**: Normative pattern for grouped settings items, with leading icons and trailing controls.
- **M3ESwitch**: Material 3 Expressive spring-animated toggle with distinct handle icons.
- **M3EButton & M3EIconButton**: Standard filled, tonal, text, and outlined action triggers.
- **M3EChip**: Status indicators and easter egg stats.
- **M3EDialog & showM3EModalBottomSheet**: Adaptive modal surfaces wrapped in `M3ESurface`, providing hero status banners, clear instructional guides, and tactile keyboard ergonomics.

## Do's and Don'ts
- **DO** use `M3EList` and `M3EListItem` for settings rows.
- **DO** use `M3ESwitch` with expressive handle icons for toggles.
- **DO** wrap any dialog or sheet subtree in `M3ESurface`.
- **DON'T** manually hack asymmetric border radii with custom tile wrappers.
- **DON'T** mix classic Material 2/3 widgets with M3E components on the same surface.
- **DON'T** use `.withAlpha(...)` or `.withValues(...)`; always use `.alphaPercent(...)`.
