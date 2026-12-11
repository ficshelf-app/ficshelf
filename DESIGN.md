# FicShelf UI conventions

Material 3 Expressive: rounded grouped surfaces, tonal depth instead of shadows, spring-animated controls, pill-shaped actions. Token values live in `lib/core/utils/design_tokens.dart` (`AppSpacing`, `AppRadius`, `AppIconSize`, `AppWeight`) and `lib/core/theme/themes.dart`; `tool/check_design_tokens.sh` enforces them on commit.

## Colors
- Seed is deep navy; depth comes from the `surfaceContainer*` roles, never box-shadows.
- `success` marks configured or successful states, `warning` offline and unsynced notices, `error` destructive zones.
- **Identity vs. attention:** primary is the default identity colour, including the account header in both local and signed-in states. Reserve `error` and neutral grey for states needing attention (sync error, cloud offline).
- **Reading status** (`scheme.readStatusSurface` / `readStatusForeground`) is the one place a status owns a whole surface: Reading is `primaryContainer`, Finished is a 14% `success` wash over `surfaceContainerHigh` (28% read as too bold), Unread and Abandoned are neutral `surfaceContainerLow`. Accent chips inside a status surface use the foreground at low alpha or `success.alphaPercent(26)`, never a solid saturated fill.

## Typography
- Use the M3E type scale (`M3ETheme.of(context).typeScale`). Titles and labels take the emphasized scale (`typography.emphasized.titleMedium`) instead of `copyWith(fontWeight: w700)`; `M3EListItem` headlines keep the regular default.
- Headlines and sheet titles (`titleLarge`, see `sheet_chrome.dart`) keep an explicit `w700`, since their emphasized variants are only w500.
- Roboto Flex is a variable font with `opsz` set per type role, so pick the matching role instead of `copyWith(fontSize:)`, which keeps the old role's `opsz`. `display` (850) is for hero numerals and the wordmark, never below `headlineLarge`. EB Garamond appears only on covers; Wrapped and covers keep their own scales.
- **Few sizes, few weights.** A surface has one display style and one regular body style. Fold status into the body line instead of stacking a bold status line between them.
- **Numbers lead.** Progress surfaces lead with the chapter number in a large display style (`displaySmall`/`headlineSmall`, `w700`, `height: 1`), baseline-aligned with a quieter "of N chapters" and a percentage at the far end.

## Layout
- Page insets: section headers 16dp, grouped lists and cards 8dp margin, forms (Details, Edit, Add) 16dp.
- Scroll views under the floating shell bar or page toolbar pad their bottom with `AppChrome.shellScrollClearance(context)`.
- `M3EAppBar.top` everywhere, with `AppBackButton` on pushed routes. Library keeps the classic `AppBar`: `M3EAppBar.top` has no `bottom` slot for its shelves/filters/sort row, and `M3EAppBar.search` is read-only.
- Grouped lists are inset `M3EList` containers separated by `AppSectionHeader` (title only; drop subtitles and example text unless they prevent a real mistake).
- **No nested boxes.** Filled fields never sit inside a card, and cards never stack in cards. Sections are a header over content on the page background; the only tinted panel on a form is the status-driven reading panel.
- **Stable layout.** Anything that changes during an async operation (sync, save, fetch) must not move the surrounding UI: constant labels, an icon swapped for a spinner (`M3ELoadingIndicator`, 24), optional status folded into one fixed subtitle.
- **Shapes:** outer list containers and hero cards use `AppRadius.lg`/`xl`; modal sheet tops and `SealedHeader` use `xxl`. Inner items in grouped lists join with `AppRadius.cornerJoin` and 2dp gaps. Never hand-roll asymmetric radii with custom tile wrappers.

## Motifs
- **`SealedHeader`:** a large rounded block with a cookie-shaped seal (`M3EShapeContainer`, `cookie12Sided`, 120dp) cropped into the top-right corner, holding one icon. Used for the Settings account, Trash summary and Milestones progress. Text reserves right padding so it never runs under the seal; Settings uses a tighter bottom padding (`AppSpacing.md`) so buttons do not float above empty space.
- **Reading hub (Details):** one card whose colour and content follow read status: Start reading (unread); chapter display with slider, steppers and Mark finished (reading); Continue reading (abandoned); date chip and rating (finished). It animates size and colour on change. While reading, Mark finished is an `M3ESplitButton` whose dropdown holds the other statuses; other states use a ⋮ `M3EMenu` ("Mark as ...").
- **Compact reading card (Dashboard quick update):** neutral `surfaceContainerHigh`, unstretched cover (`Align` inside a stretched row), chapter-led number, static progress bar, tonal −/+ buttons, and a Finish `M3ESplitButton` holding abandon. Never use the status tint here; these cards are always Reading.
- **Progress is static:** `M3ESlider` and `M3EProgressIndicator.linear`. Wavy and animated variants are too busy for a state that is always on screen.
- **Status control:** `SingleSelectButton` is a plain `M3EButtonGroup` sized to its labels. Show every option; never hide one (such as Abandoned) behind an overflow.
- **Primary action:** a filled pill labelled with a verb ("Continue reading", "Fetch details"), never an icon alone.
- **Edit form:** filled `M3ETextFormField`s under `AppSectionHeader`s, a status-tinted reading progress panel, a "Fetch details" button in the Source section that says what it replaces, and a floating `M3EToolbar` for Save and Delete.
- **Sheets:** open with `showM3EModalBottomSheet`, which already wraps content in `M3ESurface` and pads for the keyboard; add neither again. Build them from `SheetTitle` and `SheetActionBar`. Dialogs wrap their subtree in `M3ESurface`.
- **Filter groups:** `FilterSection` (an `AppSectionHeader` over the content), 16dp apart.
- **Forms protect work:** validate on Save with an inline error plus a notification; ask "Discard changes?" on ✕ or system back when dirty; read validator input from the controller, not the field value.
- **Overflow actions:** `M3EMenu.entries` behind a `standard` ⋮ `M3EIconButton` (`position: .bottomEnd`).

## Restraint and copy
- No decorative gradients, glow, side stripes, or an icon-in-circle on every row; tonal colour, shape and type carry hierarchy.
- Copy is sentence case with no "!". Short toasts drop the trailing period ("Fic added"), failures read "Couldn't <verb> <thing>. Try again", and destructive buttons name their object ("Delete library").
