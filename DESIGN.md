---
name: FicShelf
description: A fanfiction library that lives on your device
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
    fontFamily: "Roboto Flex, sans-serif"
    fontSize: "24px"
    fontWeight: 700
  title:
    fontFamily: "Roboto Flex, sans-serif"
    fontSize: "16px"
    fontWeight: 700
  body:
    fontFamily: "Roboto Flex, sans-serif"
    fontSize: "14px"
    fontWeight: 400
rounded:
  xs: "4px"
  sm: "8px"
  md: "12px"
  lg: "16px"
  xl: "24px"
  xxl: "28px"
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
- **Reading status colour (`scheme.readStatusSurface` / `readStatusForeground`):** the one place a status owns a whole surface. Reading is `primaryContainer`, Finished is a 14% `success` wash over `surfaceContainerHigh`, Unread and Abandoned are neutral `surfaceContainerLow`. Keep the finished wash quiet; a 28% tint read as too bold. Accent chips inside a status surface use the foreground at low alpha or `success.alphaPercent(26)`, never a solid saturated fill.
- **Status vs. identity:** primary is the default identity colour. The account header uses primary for both local and signed-in states. Reserve `error` and neutral grey for states that need attention (sync error, cloud offline).

## Typography
Material 3 Expressive typeScale (`M3ETheme.of(context).typeScale`):
- `headlineLarge` / `headlineMedium` for screen heroes.
- List headlines, card titles and section titles use the emphasized scale (`M3ETheme.of(context).typography.emphasized.titleMedium` / `titleSmall`, w700) rather than `copyWith(fontWeight: w700)`. Emphasized labels likewise replace bold label overrides. `M3EListItem` headlines keep the regular default.
- Sheet titles are `titleLarge` at `w700` (see `sheet_chrome.dart`). Headlines and `titleLarge` keep an explicit `w700` override, since their emphasized variants are only w500.
- `bodyMedium` / `bodySmall` for descriptions and supporting text.
- `labelSmall` for tags, badges, and metadata chips.
- **Icon sizes come from `AppIconSize`:** `sm` 16, `md` 20, `lg` 24, `xl` 40, `hero` 120. Spinners are 24.
- **App font is Roboto Flex.** It is bundled as a variable font (`wght` 100–1000, `opsz` 8–144) and set once on the theme, so any `FontWeight` renders on every platform. The theme sets each type role's `opsz` to its font size, so pick the matching role over `copyWith(fontSize:)`, which keeps the old role's `opsz`. Weights come from `AppWeight` (`design_tokens.dart`) and `tool/check_design_tokens.sh` rejects raw `FontWeight` values:
  - `light` (300): large soft text only, such as the login greeting.
  - `regular` (400) and `medium` (500): body, labels, badges.
  - `bold` (700): titles and section headers.
  - `display` (850): hero numerals and the wordmark (stat values, chapter number). Never below `headlineLarge` size.
  - Wrapped and covers keep their own expressive scales and are exempt. The only other family is EB Garamond, on covers.
- **Few sizes, few weights.** A surface uses one display style (a bold headline or the chapter number at `w700`) and one regular body style. Do not stack a titleMedium `w700` status line between them; fold status into the body line.
- **Numbers lead.** Progress surfaces lead with the chapter number in a large display style (`displaySmall`/`headlineSmall`, `w700`, `height: 1`), baseline-aligned with a quieter "of N chapters" and a percentage at the far end.

## Layout
- Mobile-first adaptive layout with standard content insets (`AppSpacing.md` / `AppSpacing.lg`).
- **Page inset:** section headers at 16dp, grouped lists and cards at 8dp margin (`AppSpacing.sm`), forms (Details, Edit, Add) at 16dp.
- **Scroll clearance:** any scroll view under the floating shell bar or page toolbar pads its bottom with `AppChrome.shellScrollClearance(context)`.
- **App bars:** `M3EAppBar.top` everywhere, with `AppBackButton` on pushed routes. Library keeps the classic `AppBar` because `M3EAppBar.top` has no `bottom` slot for its shelves/filters/sort row and `M3EAppBar.search` is read-only.
- Grouped list paradigm: Inset container lists with rounded corner groups (`M3EList`), separated by section headers (`AppSectionHeader`).
- Safe areas and bottom bar padding accounted for with generous scroll clearance.

- **Section headers** use `AppSectionHeader` (title only, no subtitle) everywhere, including forms. Subtitles and example-text helpers are removed unless they prevent a real mistake.
- **No nested boxes.** Do not put filled fields inside a rounded card. Sections are a header over content on the page background. The only tinted panel on a form is the status-driven reading panel.
- **Stable layout.** Anything that changes during an async operation (sync, save, fetch) must not move the surrounding UI: keep labels constant, swap an icon for a spinner (`M3ELoadingIndicator`, size 24) instead of changing text, and fold optional status lines into one fixed subtitle.

## Elevation & Depth
- Tonal elevation hierarchy governed by `surfaceContainer` colors instead of arbitrary box-shadows.
- Cards utilize `M3ECardVariant.filled` or `M3ECardVariant.outlined` for clear boundary definition.

## Shapes
- Outer list containers and hero cards use large rounded corners (`AppRadius.lg` = 16dp or `AppRadius.xl` = 24dp). Modal sheet top corners and `SealedHeader` use `AppRadius.xxl` = 28dp.
- Inner items in grouped lists have subtle corner joins (`AppRadius.cornerJoin` = 3dp) with 2dp gaps.
- Buttons, chips, and switches follow expressive pill/stadium shapes.

## Motifs & Patterns
- **Sealed header (`SealedHeader`):** a large rounded block with a cookie-shaped seal (`M3EShapeContainer`, `cookie12Sided`, 120dp) cropped into the top-right corner, holding one icon. Used for the Settings account, Trash summary and Milestones progress. Takes an optional `padding`; Settings uses a tighter bottom (`AppSpacing.md`) so buttons do not float above empty space. Text inside reserves right padding so it never runs under the seal.
- **Reading hub (Details):** one card whose colour and content follow read status: Start reading (unread), chapter display with slider, steppers, Mark finished (reading), Continue reading (abandoned), Finished with date chip and rating (finished). It animates size and colour on change. While reading, Mark finished is an `M3ESplitButton` whose dropdown holds the other statuses; other states put them in a ⋮ `M3EMenu` ("Mark as ...").
- **Compact reading card (Dashboard quick update):** neutral `surfaceContainerHigh`, the cover unstretched (`Align` inside a stretched row) and the same vocabulary as the hub: chapter-led number, a static progress bar, tonal −/+ buttons, a Finish `M3ESplitButton` whose dropdown holds abandon. Never reuse the status tint here, since these cards are always Reading.
- **Progress is static.** Use `M3ESlider` and `M3EProgressIndicator.linear` for reading progress. Wavy and animated variants are too busy for a state that is always on screen.
- **Status control:** `SingleSelectButton` is a plain `M3EButtonGroup` sized to its labels. Show every option; do not hide one behind an overflow.
- **Edit form:** filled `M3ETextFormField`s under `AppSectionHeader`s, a status-tinted Reading progress panel, a "Fetch details" button inside the Source section that says what it replaces, and a floating `M3EToolbar` for Save and Delete.
- **Sheets:** open with `showM3EModalBottomSheet`, which already wraps content in `M3ESurface` and pads for the keyboard; do not add either again. Build them from `SheetTitle` and `SheetActionBar`.
- **Filter groups:** `FilterSection` (an `AppSectionHeader` over the content), 16dp apart.
- **Forms must protect work:** validate on Save and show the inline error plus a notification; ask "Discard changes?" on ✕ or system back when the form is dirty; read validator input from the controller, not the field value.

## Components
- **M3EAppBar.top**: Primary screen app bar with drawer trigger and title.
- **M3ECard**: Used for top hero identity cards and danger zone containers.
- **M3EList & M3EListItem**: Normative pattern for grouped settings items, with leading icons and trailing controls.
- **M3ESwitch**: Material 3 Expressive spring-animated toggle with distinct handle icons.
- **M3EButton & M3EIconButton**: Standard filled, tonal, text, and outlined action triggers.
- **M3EChip**: Status indicators and easter egg stats.
- **M3EButtonGroup (`SingleSelectButton`):** segmented single choice, e.g. read status and fic status.
- **M3EMenu.entries:** overflow actions behind a `standard` ⋮ `M3EIconButton` (`position: .bottomEnd`).
- **M3ESplitButton:** a primary action with its alternatives in the dropdown (`m3eMenuBuilder` with `M3EMenuEntry`), e.g. Finish / Abandon.
- **M3ESlider / M3EProgressIndicator.linear:** static progress, never wavy.
- **M3EDialog & showM3EModalBottomSheet**: Adaptive modal surfaces wrapped in `M3ESurface`, providing hero status banners, clear instructional guides, and tactile keyboard ergonomics.

## Do's and Don'ts
- **DO** use `M3EList` and `M3EListItem` for settings rows.
- **DO** use `M3ESwitch` with expressive handle icons for toggles.
- **DO** wrap any dialog or sheet subtree in `M3ESurface`.
- **DON'T** manually hack asymmetric border radii with custom tile wrappers.
- **DON'T** mix classic Material 2/3 widgets with M3E components on the same surface.
- **DO** keep async states layout-stable (spinner for icon, constant labels, one subtitle line).
- **DO** use primary for default identity and keep `error` and neutral grey for exceptions.
- **DO** make the primary action of a surface obvious: a filled pill labelled with a verb ("Continue reading", "Fetch details"), not an icon alone.
- **DON'T** place filled fields inside a card, or stack cards inside cards.
- **DON'T** hide a primary option (such as Abandoned) behind an overflow glyph.
- **DON'T** use saturated solid fills for status chips; tint the surface and keep text on `onSurface`/foreground.
- **DON'T** add decorative gradients, glow, side stripes, or icon-in-circle on every row. Tonal colour, shape and type carry hierarchy.
- **DON'T** use `.withAlpha(...)` or `.withValues(...)`; always use `.alphaPercent(...)`.
- **DO** write copy in sentence case with no "!": short toasts drop the trailing period ("Fic added"), failures read "Couldn't <verb> <thing>. Try again", and destructive buttons name their object ("Delete library").
