# FicShelf — Material 3 Expressive Migration

Migrating the custom design language (AI-slop: glow shadows, hand-rolled pills,
custom dialogs/sheets/chips) to the M3E component set via
[`material_3_expressive`](https://pub.dev/packages/material_3_expressive).

## Rules

- One screen/widget at a time. Each sub-widget gets a human review gate
  (light + dark + states) before the batch commits.
- No mixing: a surface is either M3E components or Material legacy, never both.
- Kill glow `BoxShadow`s, custom pills/chips/dialogs where an M3E component
  exists. Wavy progress is a deliberate accent, not a default.
- Design direction (decided 2026-08):
  - Baseline M3E type scale (no Inter text theme; google_fonts stays only
    inside `FicCover` custom-font painters).
  - Dynamic color on where supported; seed fallback `0xFF00306B`;
    `autoTheming` brightness.
  - Keep `FicCover` procedural painters; re-map roles: metadata→`tertiary`,
    shelf→`secondary`, reading→`emphasis`, finished→`success`,
    abandoned→`danger`, milestone→`primary`. `AppSemanticColors` is removed.
  - No behavior/IA changes beyond what each phase specifies. `flutter_animate`
    stays only for list-entrance stagger until a screen is touched.

## Checkpoints

### Phase 0 — Foundation (theme swap, no UI change)

- [x] Add `material_3_expressive` to pubspec (+ `material_ui` direct dep —
      M3E 1.0.8 builds on the official extracted Material library)
- [x] Project-wide import swap: `package:flutter/material.dart` →
      `package:material_ui/material_ui.dart` (125 files; widgets shared via
      material_ui's `flutter/widgets` re-export)
- [x] `themes.dart`: `M3EThemeData.light(seedColor: 0xFF00306B)` →
      `toThemeData()` for `theme`/`darkTheme`; `DatePickerPlusTheme` and
      `google_fonts`/`system_theme` theme usage dropped early (date_picker_plus
      types are Flutter-material, incompatible with material_ui —
      `date_preset_selector.dart` keeps a prefixed `as mf` import until
      Phase 5 replaces the plugin)
- [x] `main.dart`: `M3ETheme(data:, autoTheming: true, dynamicColoring: true)`
      wrapping `material_ui.MaterialApp.router` (`M3EMaterialApp` still has no
      `routerConfig`; bare `M3ETheme` + `themeMode: .system` keeps auto_route);
      **legacy `Theme` bridge in `builder:`** — `material_ui.ThemeData` is a
      distinct type, so `flutter/material` `Theme.of` readers
      (awesome_extensions `context.surface`, third-party packages) previously
      got `ThemeData.fallback()` (light) in dark mode; `Themes.legacyTheme`
      installs a matching classic theme; filled `InputDecorationTheme`
      restored for both theme variants (fixes underlined fields)
- [ ] Gate 0: full-app walk (light, dark, dynamic color on device), zero
      layout/behavior regressions

### Phase 1 — Shell chrome

- [x] `layout.dart`: `M3EToolbar` (floating pill, horizontal) with actions
      Dashboard / Library / Settings + inline `M3EFab` beside it; FAB opens
      `FicAddDialog`
- [x] `AutoTabsScaffold(scaffoldKey:, drawer:)` — drawer is a **custom panel**:
      side-sheet-styled container (sheet tokens, squared edges per review)
      with header (matching AppBar `M3EIconButton` close, tuned to align
      4px/4px), hosting an **always-expanded `M3ENavigationRail`**
      (scrollable: false — no overscroll) with sections; Settings pinned at
      the bottom via the rail `trailing` (`M3ERailItemButton`); dashboard/
      library/shelves/milestones/trash/lucky as destinations
- [x] FicAddDialog → `M3EDialog.show` + `M3ETextField` (manual error state,
      paste/validation kept; `M3EButton.text`/`M3EButton`)
- [x] Hamburger (`ShellDrawerScope`) in the 6 tab AppBars (Dashboard,
      Library SliverAppBar, Settings, Trash, Milestones, Shelves)
- [x] Delete `custom_bottom_nav.dart`, `more_nav_sheet.dart`; edge-drag kept
- [x] Roadblocks fixed during shell:
      - auto_route's flutter-material `Scaffold`/`DrawerController`/
        `RefreshIndicator` need flutter-material `MaterialLocalizations` —
        app is on material_ui's `MaterialApp`; the app-level `builder:` now
        bridges `Localizations` with **flutter-material + flutter-widgets +
        material_ui + cupertino_ui delegates** (material_ui's own scope was
        being shadowed first — both sets required, `cupertino_ui` added as a
        direct dep)
      - the toolbar's internal `Align` stretched the bottomNavigationBar slot
        full-height → pinned to `containerSize` (64) inside a `SizedBox`;
        `elevation: M3EElevation.level2` per review
- [x] Gate 1: approved (2026-08) — light/dark, toolbar + FAB, drawer states,
      add dialog, lucky flow, localization-bridge regression test in
      `test/widgets/localization_bridge_test.dart`
- BrandingHeader + BiometricGate defer to Auth phase (Phase 2)

### Phase 2 — Auth (Login / Register / Logout + BrandingHeader + BiometricGate)

- [x] Decision: keep `Form` + `TextFormField` validators + `AutofillGroup`
      (OS autofill) on the M3E surfaces — M3ETextField has neither Form
      integration nor autofillHints in 1.0.8; fields rely on the global
      filled `InputDecorationTheme` (radius 12) instead
- [x] `auth_form_controls.dart`: `AuthSubmitButton` → `M3EButton` filled/md
      + `M3EProgressIndicator.circular` while submitting; `AuthOfflineButton`
      → `M3EButton.icon(text, wifi_off)`; `AuthRouteLink` → `M3EButton.text(xs)`;
      `AuthErrorText` → scheme `error` + type scale
- [x] `BrandingHeader` → M3E tokens (M3ETheme roles + `M3ETypeScale`,
      `M3EIcons.auto_stories`, animation sequences kept) — shared with gate
- [x] `auth_email_field.dart`: drop `CustomInputWrapper` focus-glow
      (redundant with filled field focus states); component itself stays
      for other features until their phases
- [x] `login_screen`: biometric `SwitchListTile` → `M3EListItem` +
      `M3ESwitch` (fingerprint thumb icon when enabled)
- [x] `biometric_gate`: `ElevatedButton.icon` → `M3EButton.icon(elevated, md)`
      + M3E spinner; `logout_screen`: → `M3EProgressIndicator.circularWavy`
- [x] Gate 2: approved (2026-08)
- Gotcha (resolved in 1.1.1): `M3EButtonSize`/`M3EButtonStyle`/`M3EButtonGroupAction`
  were not in the barrel before 1.1.1 and needed component-path imports; the
  barrel now exports the complete public surface — deep imports removed

### Phase 3 — Dashboard

- [x] `dashboard_screen`: `M3ERefreshIndicator.contained` (user picked the
      contained variant), kept ShellDrawerButton AppBar
- [x] `app_section_header.dart` + `app_section.dart` (shared with Settings/
      Details sections): M3E typeScale strings + `M3EButton.text(xs)` for
      text actions; `action:` slot takes caller-provided M3E components
- [x] Stats: date filter → `M3EChip`; stat tiles → material_ui `Card` shell
      (M3ECard has no per-corner radius, so the joined-corner grid keeps a
      plain Card with scheme surfaceContainerLow + `lg`/`cornerJoin` corner
      positions — matches the LWW of card-list joins; revisit if M3ECard
      grows borderRadiusBuilder); count uses M3E typeScale (Inter dropped);
      delta arrows → scheme success/danger; loading/error variants carry the
      same corner layout
- [x] Quick Update: header chip → `M3EChip`; card → `M3ECard`
      (filled/elevated, pressed navigates); `CarouselView` + FicCover
      painters + `ReadProgressControl` kept (no M3E equivalent / later
      phases)
- [x] Discovery list → `M3ECardList` (joined radii, gaps, `margin: sm`
      horizontal), shimmer skeleton rows, tertiary author/metadata tone,
      on-see-all footer row
- [x] Discovery category picker → `M3EButtonGroup` (user decision, replacing
      `M3ESegmentedButton`; `M3EButtonGroupAction` needs component-path
      import; left-aligned via `Align(.centerLeft)`, group is
      intrinsic-width)
- [x] Milestone dismiss-all → `M3EButton.text xs`; `MilestoneBanner` kept
      for the Milestones phase
- [x] Gate 3: approved (2026-08)
- `SingleSelectButton` (overflow variant) migrated to `M3EButtonGroup` +
  `LimitedButtonGroupOverflow` during the Edit phase

### Phase 4 — Library

- [x] Gate 4: approved (2026-08) — list cards, chips, sheets, search/appbar
- Leftovers carried forward: paged-list item animations (no M3E
  equivalent); `CustomInputWrapper` (edit/read/shelf fields → Edit phase)

### Phase 5 — Details + Edit/Add (incl. `date_picker_plus` → `M3EDatePickerDialog`)

- [x] 5a details: code-complete — `M3EToolbarEx` bottom toolbar,
      `M3ETextFieldEx`/`M3ETextFormFieldEx` forks (validator/initialValue/
      controller-mutex/autofill, `readOnly`+`onTap`, `content` slot for
      inline chips, `alwaysFloating`, trailing actions on the input line),
      `TagListFormField` on M3E
- [x] Snackbar rework: `AppNotifications` → `AppSnackbar`
      (`lib/core/widgets/m3e_snackbars_ex/app_snackbar.dart`), an
      overlay-anchored fork of M3E's snackbar host (keyboard-aware viewport
      anchoring, success/error/info tones, up to 3 async actions, `persist`).
      Single snackbar system — the last stock `M3ESnackbar.show` call site
      (layout lucky-dice) migrated; widget tests in
      `test/widgets/app_snackbar_test.dart`
- [x] Gate 5a: approved (2026-08) — light/dark QA on device: tones, actions,
      persist flow (Download in progress → ready), keyboard offset, bar over
      pushed routes + shell tabs
- [x] 5b edit: `date_picker_plus` removed — `edit_metadata_section.dart`
      (created/updated) → `M3EDatePicker.show`;
      `date_preset_selector.dart` range → `M3EDatePicker.showRange`
      (prefixed `as mf` import gone). Sweep: all edit sections on M3E —
      `M3ETextFormField` with `showClearButton` (replacing legacy `ClearableTextFormField`),
      `SingleSelectButton` on `M3EButtonGroup` + `LimitedButtonGroupOverflow`,
      `DateFormField` on `M3EDatePicker.show`, `TagListFormField` on the fork,
      `StarRatingFormField` kept (no M3E star-rating component); edit-screen
      toolbar on `M3EToolbarEx`
- [x] Gate 5b: approved (2026-08) — light/dark QA on device

### Phase 6 — Shelves

- [x] Shelf editing is a **full page, not a dialog** (user call: the M3E
      dialog read as a fullscreen modal — wrong shape for a form this size):
      `ShelfEditScreen` at `/shelves/edit?shelfId=` (AuthGuard), owned by
      `use_shelf_edit_controller.dart` (loads shelf, owns save/delete +
      confirm dialog + snackbars, pops `Shelf` result). `ShelfEditDialog`
      deleted; `use_shelves_controller` pushes the route; the shelf-selection
      sheet awaits the typed push result to auto-select a created shelf.
      Save/Delete live on a floating `M3EToolbar` in the bottomNavigationBar
      slot (edit-screen pattern: Save active, Delete destructive when
      editing, entrance animation); AppBar is close + title only
- [x] `shelves_screen`: loading → `M3EProgressIndicator.circular`; AppBar add
      action → `M3EIconButton`; `AppStateView` was already M3E
- [x] `ShelfBrowseCard` → content-only inside an **`M3ECardList`** (design
      pass: the first cut used independent `M3ECard`s in a plain Column —
      replaced with the Phase 3 discovery list language: joined corner radii,
      `gap: sm`, `surfaceContainerLow`, list-owned chrome + tap handling);
      hand-rolled `Container(height: 1)` divider → `M3EDivider`; edit
      `IconButton` → `M3EIconButton`; list-entrance `.animate()` stagger
      dropped (screen touched — M3E motion)
- [x] `ShelfPreview`: glow `BoxShadow` killed; `AppTypeScale` cover font
      sizes → literals
- [x] `ShelfMetaStat` → M3E scheme/typeScale (legacy `context.*` bridge
      getters dropped)
- Controller unchanged: `AppNotifications` is the AppSnackbar wrapper (Phase 5)
- `custom_dialog.dart` still alive for `run_confirmed_action` + settings
  integration dialogs — dies with Phase 7/9
- [ ] Gate 6

### Phase 7 — Trash

- [x] `runConfirmedAction` → `M3ESurface` + `M3EDialog` presented via
      **`M3EDialog.show`** (not `showDialog` — the M3E presenter supplies the
      themed scrim, system-UI wrap, keyboard-aware insets and M3E transition;
      `M3ESurface` stays because `M3EDialog`'s chrome is a bare `Container`
      with no `Material` ancestor). Cancel text + confirm `M3EButton.icon`;
      destructive confirms get `scheme.error`/`onError` fill via
      `M3EButtonDecoration`. All trash confirms (per-fic delete, restore all,
      clear all) flow through it; `custom_dialog.dart` now has only the
      settings users left (Phase 9)
- [x] `trash_screen`: loading → `M3EProgressIndicator.circular`; fic list →
      `M3ECardList` (joined corners, `surfaceContainerLow`, list-owned
      chrome, semantic labels) — shelves/discovery list language
- [x] `TrashFicTile` → content-only row (title/author + `M3EIconButton`
      restore / destructive delete-forever) inside the list
- [x] `TrashBatchActionsCard` → `M3ECard` outlined; `FilledButton.icon` pair
      → `M3EButton.icon` (Clear All **destructive** via error fill); M3E
      scheme/typeScale tokens
- [ ] Gate 7

### Phase 8 — Milestones

- [x] `milestones_screen`: `RefreshIndicator` → `M3ERefreshIndicator.contained`
      (dashboard precedent); loading → `M3EProgressIndicator.circular`;
      `AnimateList` entrance stagger dropped (screen touched — M3E motion)
- [x] `MilestoneBanner` → `M3ECard` filled with `primaryContainer` fill
      (milestone→`primary` role remap); dismiss → `M3EIconButton`; M3E
      typeScale
- [x] `MilestoneTile` → M3E scheme/typeScale; milestone tone →
      `primary`/`primaryContainer`/`onPrimaryContainer`; joined-corner
      Material shell kept (stats-grid precedent — M3ECard has no per-corner
      radius); `AppTypeScale.micro` → literal
- [x] `MilestonesSummaryRow` tiles → `M3ECard` filled `surfaceContainerLow`;
      tones on M3E scheme
- [x] `AppSemanticColors` milestone users gone; remaining semanticColors
      users (details metadata, settings finished) die with their phases
- [ ] Gate 8

### Phase 9 — Settings + About

- [x] `integration_settings_dialogs.dart` (BookFusion / AO3 Session) →
      `M3ESurface` + `M3EDialog` via `M3EDialog.show`; body text folded into
      the form column on `typeScale.bodyMedium`; actions Cancel text /
      destructive Clear (error foreground) / Save filled icon
- [x] `use_settings_controller.onChangePassword` → same treatment (form +
      visibility toggle kept inside the M3E dialog)
- [x] `custom_dialog.dart` **deleted** — all users migrated
- [x] `SettingsTile` → M3E scheme/typeScale tokens (joined-corner Material
      shell kept — settings list corner-join layout, stats-grid precedent)
- [x] `about_screen` → `M3ECard` outlined hosting embedded `M3EListItem`s
      (`M3EListItemScope`); footer on M3E typeScale
- [x] `settings_screen`: `AnimateList` stagger dropped (screen touched)
- [x] `settings_account_section`: sync spinner → `M3EProgressIndicator.circular`
- [x] `settings_integrations_section`: `semanticColors.finished` →
      `scheme.success` — **`AppSemanticColors` now fully retired**
- [x] Presenter sweep: shelf-selection sheets (edit form field + library
      shelf filter) → `M3EBottomSheet.show` (themed scrim, system-UI wrap,
      M3E slide transition — same gap `M3EDialog.show` fixed for dialogs).
      `celebration_overlay.dart` keeps raw `showDialog` deliberately — it's
      a transparent full-screen confetti effect, not a dialog surface
- [ ] Gate 9

## Cross-cutting (per phase)

- Delete wrappers as they die: `custom_dialog.dart`, `custom_filter_sheet.dart`,
  `custom_bottom_nav.dart` (done), `custom_input_wrapper.dart`,
  `custom_shimmer.dart`
- Radius literals → `M3EShapes`; keep `AppSpacing`; drop `AppRadius`/
  `AppTypeScale` as screens migrate
- Remove `google_fonts` theme usage, `system_theme` (after seed fallback
  confirmed), `date_picker_plus` (Phase 5), `fade_shimmer`/
  `loading_animation_widget` when replaced by M3E loaders
- `flutter_animate` → M3E springs on touched surfaces; `flutter analyze`
  clean + unit suites green before each gate

## Notes / decided in review

- **Stack decision (user, 2026-08): M3E 1.0.8 + `material_ui` 1.0.1** —
  material_ui is the official Flutter Material library extracted to a package;
  app Material imports use `material_ui/material_ui.dart`, not
  `flutter/material.dart`; skill + local checkout (`origin/main`) updated to
  the matching version. Upgraded 2026-08-28 to **M3E 1.1.1 + `material_ui`
  1.1.0 + `dynamic_color` 2.1.0** (harmonized stack; barrel now complete —
  deep component imports dropped via `dart fix`; date/time picker dialogs
  re-aligned to Material specs; `M3EYearPicker` lost `mode`/`onModeChanged`,
  unused here). Upgraded 2026-09-25 to **M3E 1.1.3 + `material_ui` 1.4.0** —
  see the consolidation note below
- **Consolidated with upstream 1.1.3 (2026-09-25)**: the fork merged
  `paadevelopments/material_3_expressive` `v1.1.3` (zero conflicts; verified
  the post-merge delta vs the tag is exactly the five fork features). Note the
  toolbar work is **not** upstream — `M3EToolbarLabelMode` and per-action
  `color` remain fork-only and must be re-applied at every future merge.
  1.1.3 is heavily breaking; the app absorbed the compile-breaking parts:
  `toggle_button_group/` → `button_group/` with `M3EToggleButtonDecoration` →
  `M3EButtonDecoration` (re-ported in `LimitedButtonGroupOverflow`),
  `M3EButtonGroupAction.checkedIcon` → `selectedIcon`, and `material_ui`
  1.4.0. Accepted without migration (design, not breakage): `M3EIconButton`
  default `variant` is now `filled`, and `M3EFabSize.medium` grew 56→80dp —
  re-check the 64dp shell bottom-bar slot for FAB overflow. Fork test suite:
  425 passing; app: 94 passing
- **Forks (2026-08-28, re-applied 2026-09-25)**: `material_3_expressive`
  resolves to a local checkout at `~/Development/material_3_expressive`
  (path dep). The in-app forks moved into the package: `M3ETextFieldEx` →
  `M3ETextField` (gained `readOnly`/`onTap`/`content`/`alwaysFloating`/`autofillHints`),
  `M3ETextFormFieldEx` → `M3ETextFormField` (new package component, includes
  the cursor-safe controller-mutex guard), `M3EToolbarEx` → `M3EToolbar`
  (gained `M3EToolbarLabelMode` `.activeOnly`/`.always`/`.selectedIcon`,
  per-action `color`, inline destructive styling). Range calendar now anchors
  its initial month on the selected start date ?? current date (was: always
  `firstDate`). The overlay snackbar stays app-local
  (`core/widgets/m3e_snackbars_ex/`) until the planned download UI replaces
  it. Shell bottom bar uses app-managed `active:` flags (not toolbar
  selection mode) so re-tapping the active tab still fires `onSelect`
  (library search focus)
- **Upstream 1.1.6 sync (2026-10-08)**: Merged upstream tag `v1.1.6` into fork.
  Carries bottom-sheet exit bounce fix (skipping detent re-settle while the
  sheet is exiting), carousel gradient scrim support, slider tick styling
  updates, and bump to material_ui 1.6.0. All FicShelf contributions
  (`M3ETextFormField`, toolbar `labelMode`/styling, range calendar month
  anchoring) verified intact. Fork test suite: 682 passing; app: 136 passing.
- `M3EMaterialApp` cannot host `routerConfig` (built on `MaterialApp`), so the
  app uses bare `M3ETheme` + `material_ui.MaterialApp.router` with
  `themeMode: .system`
- First-party Flutter-Material plugin types (`date_picker_plus`
  `DateTimeRange`/`ThemeExtension`) are incompatible with material_ui types;
  `DatePickerPlusTheme` extension dropped early; `date_picker_plus` removal
  stays in Phase 5 (`M3EDatePickerDialog`)
- Bottom toolbar = Dashboard + Library + Settings; drawer holds
  Shelves / Milestones / Trash / Feeling Lucky (Settings promoted to the
  toolbar; "More" removed)
- Drawer opens via hamburger in each tab screen's AppBar (shell has no AppBar;
  screens own their AppBars — they migrate to `M3EAppBar` in later phases)
- FAB is a standalone `M3EFab` inline with the toolbar (not the toolbar's FAB
  slot, not the Scaffold FAB slot)
- Route widget tests hang at harness boot in the sandbox — UI verification is
  manual at each gate
