# M3 Expressive patterns for task and form bottom sheets (no hero header)

Scope: redesign of the Add-fic, BookFusion and AO3 sheets without the sealed header block.
Date: 2026-10-24. Local package: `/home/user/Development/material_3_expressive` (called "the package" below).

## Source confidence (read first)

- m3.material.io pages (bottom sheets, button groups, split buttons, lists, text fields, motion, progress) are client-rendered. WebFetch returned only the page title for every one I tried, so **I could not read the Material 3 spec text itself**. Spec-level claims below are limited to what the primary-source mirrors say: the Material Components Android docs, the Compose Material3 KDoc, the Flutter framework source and the Google Design research article. Everything else is labelled **Inference**.
- Local code is cited by path. All behaviour descriptions come from reading the package source, not from running it.

## 1. Summary

1. **A sheet needs no hero.** The Android bottom-sheet docs list only four anatomy parts: container, optional drag handle, content, and scrim for modal sheets. They give no rule for titles, headers or action placement ([BottomSheet.md](https://github.com/material-components/material-components-android/blob/master/docs/components/BottomSheet.md)). The Compose KDoc is the same: the handle is an "optional visual marker", content is free-form ([ModalBottomSheet.kt](https://github.com/androidx/androidx/blob/androidx-main/compose/material3/material3/src/commonMain/kotlin/androidx/compose/material3/ModalBottomSheet.kt)). A plain title row is within spec. **Inference:** personality should come from interactive components, not a decorative header.
2. **The Expressive mode switch is the connected button group.** The Material Components docs say the connected group "replaces the segmented button, which is deprecated", with 2dp spacing, 8dp inner corners and fully round outer corners ([ButtonGroup.md](https://github.com/material-components/material-components-android/blob/master/docs/components/ButtonGroup.md)). The same page says a toggle group should show all options and the current selection. That is the AO3 account/token switch, and it matches the FicShelf rule "show every option".
3. **A split button fits "Fetch details" plus "Enter manually".** Compose KDoc: the trailing button "performs a secondary action that is contextually related to the primary action", and the trailing toggle's corners "morph to `full`" when checked ([SplitButton.kt](https://github.com/androidx/androidx/blob/androidx-main/compose/material3/material3/src/commonMain/kotlin/androidx/compose/material3/SplitButton.kt)). Tradeoff: it hides the fallback in a menu (see section 3).
4. **Text fields already carry most of the "form personality".** The package `M3ETextField` has `showPasswordToggle`, `showClearButton`, `supportingText`, `errorText`, `leading` and `trailing`. The Android docs: helper and error text share one slot and replace each other, error icon is tinted `colorError`, a leading icon with no click listener is decorative ([TextField.md](https://github.com/material-components/material-components-android/blob/master/docs/components/TextField.md)). Filled has more emphasis, outlined suits forms with many fields (same page).
5. **Instructions: collapse them.** No primary source mandates a "how do I get this" pattern. The package ships `M3EList` with expandable rows (`initiallyExpanded`, `M3EListItem.expanded`), which implements a disclosure row without any new widget. **Inference.**
6. **Status is a quiet row, not a banner.** The Chip docs say nothing about status ([Chip.md](https://github.com/material-components/material-components-android/blob/master/docs/components/Chip.md)); they define assist, filter, input and suggestion chips as actions, filters and inputs. For "Connected" use a text/icon line in the `success` role, or an `M3EListItem`. **Inference**, consistent with DESIGN.md.
7. **Submit feedback = icon-to-spinner swap, then in-place success, then pop and snackbar.** `M3ELoadingIndicator` is the Expressive morphing indicator. Compose marks it experimental and offers a contained variant ([LoadingIndicator.kt](https://github.com/androidx/androidx/blob/androidx-main/compose/material3/material3/src/commonMain/kotlin/androidx/compose/material3/LoadingIndicator.kt)). Snackbars are for "a process the app has performed", brief and non-blocking ([Snackbar.md](https://github.com/material-components/material-components-android/blob/master/docs/components/Snackbar.md)).
8. **The app currently uses the wrong sheet host for Expressive.** `showM3EModalBottomSheet` (`lib/core/widgets/m3e_surfaces.dart:22`) wraps Flutter's `showModalBottomSheet`. The package's `M3EBottomSheet.show` adds spring enter/settle, a spring scrim, `onDismissRequest` (veto), and `initialValue`. Switching needs a keyboard-inset check (section 4).

Design-limits note from Google Design: expressive gains came from colour, shape, size, motion and containment (key actions found "up to four times faster"), but "when basic interaction paradigms are broken, expressive design can lead to poor usability" ([design.google](https://design.google/library/expressive-material-design-google-research)). Keep labels and the verb-labelled primary pill.

## 2. Pattern catalogue

Each entry: what it is, source, how it avoids the hero, local widget.

### 2.1 Sheet host and anatomy

- **What:** container (surfaceContainerLow, 28dp top corners, 640dp max width, 1dp elevation), optional 32x4 drag handle, content, scrim for modal.
- **Source:** Android defaults `colorSurfaceContainerLow`, `cornerExtraLarge`, 1dp, 640dp, handle min target 48dp ([BottomSheet.md](https://github.com/material-components/material-components-android/blob/master/docs/components/BottomSheet.md)); Flutter handle `Size(32,4)`, `onSurfaceVariant` at 0.4 opacity ([bottom_sheet.dart](https://github.com/flutter/flutter/blob/master/packages/flutter/lib/src/material/bottom_sheet.dart)). The package matches: `lib/components/bottom_sheets/styles/m3e_bottom_sheet_theme.dart:19-48` (`topCornerRadius 28`, `handleWidth 32`, `handleHeight 4`, `scrimOpacity 0.32`, `enterSpring = M3EMotion.spatialDefault`).
- **No hero:** the handle plus a title is the whole header.
- **Widget:** `M3EBottomSheet.show<T>(context, builder:, showDragHandle:, isDismissible:, enableDrag:, initialValue: M3EBottomSheetValue.expanded, onDismissRequest:, labels:)` (`m3e_bottom_sheets.dart`, `show`). `.showAdaptive(title:, sideSheetActions:)` swaps to `M3ESideSheet` at 840dp. `expandToFullScreen` + `fullScreenTitle` gives a 64dp header with a close button, which is only for full-screen.
- Notes: `collapsed` is "capped at half the screen" (`m3e_bottom_sheet_enums.dart`), so form sheets should pass `initialValue: expanded` ("content height, up to the screen minus the top margin").

### 2.2 Plain title row with trailing status

- **What:** left-aligned title (`typeScale.titleLarge`, w600) with a trailing status text or chip. **Inference** (no spec text on sheet titles). The package's own full-screen header uses `titleLarge` (`components/m3e_bottom_sheet_header.dart`).
- **Avoids hero:** one text style, no tinted block, no icon container. The current BookFusion/AO3 sheets already do this but add a 28dp icon-in-box, which DESIGN.md forbids ("no icon-in-circle"). Drop the icon box.
- **Widget:** `Row(Text, Spacer, status)`. A section header is `AppSectionHeader` per DESIGN.md.

### 2.3 Connected button group for mode choice

- **What:** one segmented-looking row whose selected item goes fully round and whose neighbours keep 8dp inner corners.
- **Source:** [ButtonGroup.md](https://github.com/material-components/material-components-android/blob/master/docs/components/ButtonGroup.md) (connected replaces segmented); Compose: connected groups use `connectedLeading/Middle/TrailingButtonShapes` and a full-corner `connectedButtonCheckedShape` ([ButtonGroup.kt](https://github.com/androidx/androidx/blob/androidx-main/compose/material3/material3/src/commonMain/kotlin/androidx/compose/material3/ButtonGroup.kt)).
- **Avoids hero:** it is the sheet's single bold shape moment, and it is interactive.
- **Widget:** `M3EButtonGroup(type: M3EButtonGroupType.connected, actions: [M3EButtonGroupAction(label:, icon:, selectedIcon:)], selectedIndex:, onSelectedIndexChanged:, selectionRequired: true, haptic: M3EHapticFeedback.light, size:, style:, spacing:, density:)` (`button_group/m3e_button_group.dart`). Existing `SingleSelectButton` uses the default `standard` type; for a two-way mode switch use `connected`.
- Alternative: `M3ESegmentedButton<T>` (2-5 segments, `showSelectedIcon`, `density`) exists but is the deprecated-in-Expressive form. Only for visual parity with older screens.
- Unverified: whether the group stretches to full width. `M3EButtonGroupAction.width/minWidth` exist; test in the sheet.

### 2.4 Split button

- **What:** primary action plus a related secondary action menu; the chevron half morphs when open.
- **Source:** [SplitButton.kt](https://github.com/androidx/androidx/blob/androidx-main/compose/material3/material3/src/commonMain/kotlin/androidx/compose/material3/SplitButton.kt): filled for important/final actions; outlined pairs with a filled one for an alternative.
- **Widget:** `M3ESplitButton<T>(items: [M3ESplitButtonItem...], onPressed:, onSelected:, label:, leadingIcon:, size:, style: M3EButtonStyle.filled|tonal|outlined|elevated, enabled:, decoration:)` (`split_buttons/m3e_split_buttons.dart`). `M3EButtonStyle.text` is asserted out. Menu style can be popup or bottom sheet (`M3ESplitButtonMenuStyle`).
- **Fit:** Add sheet only. Not for the credential sheets (nothing secondary).
- **Drawback:** DESIGN.md says do not hide a primary option behind overflow. "Enter manually" is a fallback, but a hidden menu lowers discoverability. A visible text button is the safer baseline.

### 2.5 Text fields: URL, secret and paste

- **Widget:** `M3ETextField` / `M3ETextFormField` (`text_fields/m3e_text_fields.dart:57-110`, `m3e_text_form_field.dart:23-73`). Options that matter:
  - `label`, `placeholder`, `supportingText`, `supportingTextOnFocusOnly`, `errorText`, `showErrorIcon` (default true).
  - `leading`, `trailing` (any widget), `showClearButton`, `showPasswordToggle` (needs `obscureText`, single line), `autofillHints`, `isRequired`, `variant` (`filled`/`outlined`), `density`.
- **Secret fields:** use `obscureText: true, showPasswordToggle: true` (already used). Android: password toggle is a trailing end-icon mode, clear-text a separate mode ([TextField.md](https://github.com/material-components/material-components-android/blob/master/docs/components/TextField.md)). The package gives only one `trailing` slot beside the built-in toggle. Unverified: whether a custom `trailing` coexists with `showPasswordToggle`. BookFusion and AO3 token fields currently set both, so check the rendering.
- **Paste affordance:** no primary source defines a paste pattern. Existing code (trailing `M3EIconButton` paste, swap to clear) is fine. **Inference:** a `M3EChip(type: M3EChipType.suggestion, label: 'Paste link', leading: Icon(content_paste))` under the field matches the Chip definition "presenting dynamically generated suggestions" and gives a larger tap target than a 20dp icon. Do not read the clipboard silently (privacy prompt on newer Android is a platform behaviour I did not verify).
- **Error:** helper and error text share one slot (Android doc above), which also suits the "stable layout" rule. Reserve the supporting row by passing `supportingText` always.

### 2.6 Instruction disclosure ("how do I get this")

- **What:** a collapsed row that expands into numbered steps.
- **Source:** no spec text; the package supplies the mechanism. **Inference.**
- **Widget:** `M3EList(itemCount: 1, itemBuilder: ... M3EListItem(headline: 'How to get a token', leading: Icon(...), expanded: M3EExpandableExpanded.content(child)), initiallyExpanded: {}, allowMultipleExpanded: false, onExpansionChanged:, expandMotion:, collapseMotion:)` (`lists/m3e_lists.dart:78-110`, `components/m3e_list.dart:10-60`, `components/m3e_expandable_expanded.dart:27`). `M3EExpandableExpanded.list` takes more rows; `.content` takes any child.
- **Numbers:** render as typographic "1." in `labelMedium` or `titleSmall`, not circled badges (the current `_InstructionSteps` uses 18dp circles; DESIGN.md "no icon-in-circle on every row" arguably covers it).
- **Default state:** expanded on first connect (the user needs the steps), collapsed when changing an existing key. **Inference.**
- Drawback: an `M3EList` wrapper puts a tinted container behind the row; the "no nested boxes" rule applies only to fields inside cards, but keep the disclosure outside the field group.

### 2.7 Connected / not-connected status

| Option | Source | Fit |
|---|---|---|
| Text line with `check_circle` in `scheme.success`, in the title row | FicShelf `_ConnectedStatusBadge` today | Cheap, already implemented. |
| `M3EListItem(headline: 'Connected as @name', supportingText: 'Auto-renew on', leading: Icon(check_circle, success), trailingText:)` | `lists/m3e_lists.dart:78` | Replaces the whole form when connected; supports a second line. |
| `M3EChip(type: assist, label: 'Connected', leading: Icon)` | Chip.md: no status guidance | **Not recommended.** Chips are actions; status chips conflict with DESIGN.md "no saturated fills". |
| `M3EBadge` | `badges/m3e_badges.dart` | Count/dot overlay on an icon; wrong tool here. |
| Snackbar | [Snackbar.md](https://github.com/material-components/material-components-android/blob/master/docs/components/Snackbar.md) | Transient confirmation only, after the sheet pops. |
| Inline banner | No M3 banner component in the package list (`lib/components/*`) | Would need custom; skip. |

- **Success colour:** `M3EColorScheme.success` exists (`foundations/color/m3e_color_scheme.dart:57,91`). Use it for the icon and text, with at most a 12-14% wash (DESIGN.md).

### 2.8 Disconnect and change actions as list rows

- **What:** after connecting, show account details plus rows "Change key" and "Disconnect" instead of a footer.
- **Widget:** `M3EList` of `M3EListItem(headline:, onTap:)`, with the destructive row text in `scheme.error`. **Inference.** Avoids a footer of three mismatched buttons, and keeps the header-free layout calm.

### 2.9 Primary action, loading and success in place

- **Primary:** `M3EButton.icon(size: M3EButtonSize.md|lg, style: filled, icon:, label:, onPressed:)`. Sizes `xs..xl` and `M3EButtonSize.custom` exist (`buttons/enums/m3e_button_enums.dart`). Google's research ties larger key actions to faster discovery ([design.google](https://design.google/library/expressive-material-design-google-research)).
- **Loading:** `M3EButton` has no `isLoading` prop (grep of `buttons/m3e_buttons.dart`, only press-feedback options). Swap `icon` for `M3ELoadingIndicator(size: 20)`, keep the label, set `onPressed: null`. Do not change label text (DESIGN.md "Stable layout"); the current AO3 button changes "Log In" to "Logging in...", which breaks it.
- **Loading widget:** `M3ELoadingIndicator({variant: defaultStyle|contained, color, containerColor, size, semanticLabel, morphInterval, morphSpring...})` (`loading_indicator/m3e_loading_indicator.dart`). `size` cannot combine with `indicatorSize`/`container*`. Compose: "indeterminate" animates and morphs "as long as it is visible"; contained variant sits in a coloured container ([LoadingIndicator.kt](https://github.com/androidx/androidx/blob/androidx-main/compose/material3/material3/src/commonMain/kotlin/androidx/compose/material3/LoadingIndicator.kt)). On a filled button use `color: scheme.onPrimary`.
- **Success in place (Inference):** after success, swap the spinner for a `check` icon and the form region for the "Connected as ..." row (2.7), hold about 600 ms, `Navigator.pop`, then snackbar. This uses `AnimatedSwitcher`/`AnimatedSize` with `M3EMotion.expressiveSpatialDefault` (stiffness 380, damping 0.8; `foundations/interaction/m3e_motion.dart:104`) so the height does not jump. Keep the sheet's height by reserving the status row.
- **Snackbar after pop:** `M3ESnackbar.show(context, message:, actionLabel:, onAction:, showCloseButton:, duration:)` (`snackbar/m3e_snackbar.dart`). The app currently routes through `AppNotifications`; keep that unless unifying.

### 2.10 Motion, shape morph, haptics

- **Springs:** the package exposes `M3EMotion.spatialFast/Default/Slow` (stiffness 1400/700/300, damping 0.9; "for size, position, and shape morphs" per the source comment), `expressiveSpatialFast/Default/Press/Slow` (overshoot), `effectsFast/Default` (`foundations/interaction/m3e_motion.dart:81-125`). Bottom sheet enter and settle use `spatialDefault`, scrim uses `effectsDefault`. **Inference:** spatial springs for size/position, effects springs for colour/opacity. I did not find the spec text; the naming is from the package.
- **Shape morph:** connected groups, split-button trailing toggle (Compose KDoc above) and `M3EButton.isSelected/selectedIcon/selectedLabel` give press and select morphs. `M3EButtonShape.round|square` toggles shape family. `M3EShapeContainer` / `M3EShapeKind` (cookie, etc.) is the hero-seal mechanism; **avoid** for these sheets.
- **Haptics:** `M3EHapticFeedback { none, light, medium, heavy }` (`foundations/interaction/m3e_haptics.dart:13`). Settable on `M3EButtonGroup.haptic` and `M3EList.haptic`; `M3EButton` has none (it uses `enableFeedback`). No primary spec text on when to fire. **Inference:** `selectionClick` for mode change, paste, clear; `mediumImpact` on success; `vibrate` on validation failure (what the app already does via `HapticFeedback`).

## 3. Per-sheet recommendations

All three sheets: `M3EBottomSheet.show` with the standard handle; title row; no tinted header block; primary filled pill labelled with a verb; success colour for connected state.

| Aspect | Add fic (URL) | BookFusion | AO3 |
|---|---|---|---|
| Header | Title "Add fanfiction" only; supporting text under the field ("AO3, FFN or SIYE") instead of a message paragraph | Title "BookFusion", trailing success text "Connected" when set. No icon box. | Title "AO3 session", trailing "Connected" or "Auto-renew on". No icon box. |
| Connected status | n/a | `M3EListItem` "API key saved" (success check) + rows "Change key", "Disconnect"; no form shown | `M3EListItem` "Connected as @name" with supporting "Auto-renew on" or "Session token"; rows "Change account", "Disconnect" |
| Mode choice | none; manual entry is the secondary route | none | `M3EButtonGroup` connected, 2 actions, "Account" and "Session token", `selectionRequired`, `haptic: light`; mode switch changes only the form region (reserve min height) |
| Instructions | none | Collapsed `M3EList` disclosure "Where do I find my key?" with 3 plain numbered lines; expanded on first connect | Same disclosure inside token mode only, 3 browser steps; not shown in account mode |
| Field(s) | `M3ETextField` URL, `leading` link icon, `trailing` paste (empty) / clear (filled), `errorText`; optional "Paste link" suggestion chip | `M3ETextFormField` obscured, `showPasswordToggle`, paste, `supportingText: 'Stored in your device keychain'` | Account: username + password (`AutofillGroup`), toggle; token: obscured field with paste |
| Primary | "Fetch details" filled pill, arrow icon | "Save key" filled pill | "Log in" (account) / "Save token" (token) |
| Secondary | "Enter manually" text button on the left of the action bar (baseline). Optional: fold into `M3ESplitButton` if the team accepts a hidden fallback | "Back" only when changing an existing key | "Back" only when changing an existing connection |
| Submit and loading | Synchronous; validate, haptic, pop, push route. No spinner needed | Local save; no spinner. Validate, medium haptic, pop, snackbar | Account login is the only async path: icon becomes `M3ELoadingIndicator(size: 20)`, label stays "Log in", fields disabled. On success swap to the connected row, hold briefly, pop, snackbar |
| Dirty protection | `onDismissRequest` returns false if the field has text (DESIGN.md "Forms must protect work") | Same, when the key field is non-empty | Same, plus block dismiss while logging in |

Footer: reuse `SheetActionBar` (divider-topped, secondary left, primary right) from `lib/core/widgets/sheet_chrome.dart`. Remove `SheetHero` from `sheet_chrome.dart` once the three sheets stop using it (that is a separate refactor commit per AGENTS.md).

## 4. Open questions and package gaps

- **Spec text not read.** m3.material.io was unreadable. Anything about sheet title style, button-group sizing in sheets, haptic timing or "when to use a loading indicator vs progress indicator" is unconfirmed. Compose's KDoc does not compare the two either; Android's ProgressIndicator.md says nothing about the loading indicator.
- **Keyboard handling in `M3EBottomSheet`.** `grep viewInsets lib/components/bottom_sheets` found nothing. The app's helper adds `viewInsets.bottom` padding around `showModalBottomSheet`. Compose's sheet handles IME via window insets (KDoc). Test the package sheet with the keyboard up before migrating, or wrap the builder with the same padding.
- **No `isLoading` on `M3EButton`.** Spinner-in-button is manual (swap `icon`). Candidate for a tiny app wrapper only if used in 3+ places (Rule of Three).
- **No banner or status component.** Status is built from `M3EListItem` or `Row`+`Icon`.
- **`trailing` plus `showPasswordToggle`.** Not verified to coexist; check `text_fields/components/m3e_text_field_build.dart` or render it.
- **Connected group width.** Full-width stretch not verified.
- **Numbered lists.** The package has no ordered-list widget; use `Row`/`Text` or an `M3EListItem` with `overline`/`leading` text.
- **Split-button menu on small screens.** `M3ESplitButtonMenuStyle` offers popup or bottom-sheet menu; a sheet-from-sheet is awkward. Prefer popup.
- **Compose widgets are experimental.** `LoadingIndicator` and `ButtonGroup` are `@ExperimentalMaterial3ExpressiveApi`; the package follows them and may change.
