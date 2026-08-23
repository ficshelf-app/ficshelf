# FicShelf Architecture Migration Plan

Adaptation of the "Feature-First, Reactive-Drift" migration spec to the FicShelf codebase as it exists today (post-commit `338a0e2`).

> Review status: subagent-reviewed 2026-08-23 — **verdict: approve-with-changes**; all findings (fics_dao import touchpoint, 1a build_runner regen, layout.dart extraction wording, add-screen-in-edit, filter_sheet split, import counts, Q4 correction, controller behavior notes) incorporated below. Q1-Q4 confirmed; Q5 (1a/1b/1c split) retained.

> Execution status: Phase 0 ✅ · Phase 1a ✅ · Phase 1b ✅ · Phase 1c ✅ · Phase 2 ✅ (all screens moved to `features/` with controller-hook patterns; `lib/routes/` holds only `layout.dart`) · Phase 3 ✅ (`lib/router.dart` → `lib/routes/router.dart`; emptied `lib/routes/fics/` deleted; stale root `router.gr.dart` + imports swept; `lib/components/` and `lib/models/` long gone). Note: `celebration_overlay.dart` found zero importers during 1b (dead-code suspect; kept under `core/widgets/domain/` pending deletion decision).

---

## 1. Spec-to-Codebase Vocabulary Mapping

| Spec term | FicShelf reality |
| --- | --- |
| `CatalogScreen` / catalog feature | `LibraryScreen` at `lib/routes/fics/library/library_screen.dart` (462 lines) |
| `Item` / `List<Item>` | `Fic` / `List<Fic>` (Drift table row, `lib/database/database.dart`) |
| `features/catalog/` | `features/fics/library/` (preserves the existing `fics` domain grouping) |
| `viewer` feature | `fics/details` + `fics/edit` + `fics/trash` |
| `AppDatabase` in `core/database/` | `Database` in `lib/database/database.dart` (Drift, schemaVersion 3) |
| `core/theme/` | `lib/themes.dart` |
| `my_app` | `ficshelf` |
| N/A (spec has no equivalent) | `Shelves` domain: `features/shelves/`, `features/dashboard/`, `features/milestones/`, `features/auth/` |

"Naming" is the single most consequential adaptation: the spec's example names (`catalog`, `Item`) are templates; the repo's domain language (`library`, `Fic`, `Shelf`) is preserved so route names (`LibraryRoute`), DAOs, and domain models keep their identity.

## 2. Current-State Compliance Audit

Already compliant with the migration spec (verified against code):

- **Reactive Drift**: screens subscribe via `useStream(useMemoized(() => dao.xxx().watch()))` — 15 usages across 11 files (e.g., `details_screen.dart:48-51`).
- **DAO enforcement**: zero raw queries in `lib/routes/`; all DB access flows through `FicsDao` / `ShelvesDao`.
- **State paradigm**: flutter_hooks everywhere; no Provider/Riverpod/Bloc anywhere in the repo.
- **Feature-organic routes**: `lib/routes/<feature>/{components,hooks,models}/` already exists; this migration generalizes it.
- **DI**: all services are `@singleton` via injectable + `getIt`; screens already resolve via `getIt<...>()`.

Gaps to close (the actual work):

1. Folder layer structure: `lib/components/`, `lib/models/`, `lib/database/` are layer-first; no `lib/core/`, no `lib/features/`.
2. Screen-size problem: `library_screen.dart` = 462 lines, `settings_screen.dart` = 542.
3. No controller-hook abstraction exists at screen level (screens mix logic and layout).
4. DAO layer depends on route-local models (`fics_dao.dart` imports `routes/fics/library/models/search_criteria.dart`) — acceptable once models live under `features/`, but should stay the only such cross-import.
5. Cross-feature shared widgets (`ShelfSelectionSheet`, `FicCover`, `ReadProgressControl`, `FicAddDialog` family) currently in global `lib/components/` — need a home under the new structure.

## 3. Architecture Decisions (review targets)

### D1 — Feature folder naming: `features/fics/library` (recommended)
Preserve the existing domain grouping (`routes/fics/*` → `features/fics/*`): `features/fics/library|details|edit|trash` (note: `AddScreen extends EditScreen` inside `lib/routes/fics/edit/edit_screen.dart:311`, so "add" is subsumed by the edit feature). Flattening per spec's literal `features/catalog` would orphan `details/edit/trash` outside domain grouping. Same pattern for `features/settings`, `features/shelves`, `features/dashboard`, `features/milestones`, `features/auth`.

### D2 — Preserve paginated reactive list (deviation from literal spec)
Spec step 3 requires `Stream<List<T>>` ("watchX()") per query. The library list is infinite-scroll paginated (page size 20, `PagingController`). Converting to a full `watch()` of the whole filtered set would change page-load semantics, filtering UX, and query contracts, and would be a regression. Reactivity to Drift writes is already implemented: `use_fic_pagination.dart:96-106` subscribes to `tableUpdates` on `fics` and `ficShelves` and debounces `PagingController.refresh()`. `searchFics` re-queries Drift per page, so the paging buffer is a read-through cache, not a second source of truth.

**Outcome:** keep `PagingController` + `searchFics` + tableUpdates; hoist the hardcoded `pageSize: 20` (use_fic_pagination.dart:48) to a const. The literal `watchItems` stream pattern is implemented in every *unpaginated* screen already and remains the pattern there. A `watchSearchFics()` stream can be added later without changing the pagination path.

### D3 — Filters stay URL-driven (deviation from spec's controller example)
The spec's controller reads `searchController.text` and derives the query. In FicShelf, filters are route `@QueryParam`s; the library re-navigates (`LibraryRoute(q: value, ...)`) on search/filter change. The controller therefore takes a typed input (`LibraryQuery`) and owns the debounced navigate-on-type behavior instead of reading its own text.

### D4 — Shared cross-feature widgets stay in ONE shared root
`lib/core/widgets/` is the single shared home: strictly generic atoms at the top level (`custom_input_wrapper`, `custom_shimmer`, `app_state_view`, etc.); cross-feature domain widgets in `lib/core/widgets/domain/` (`fic_cover.dart`, `shelf_selection_sheet.dart`, `read_progress_control.dart`, `add_dialog.dart` family). Rationale: one shared root, no third top-level concept (`shared/`), matches spec's "core/widgets" as the shared design-system home. Files are *moved, not rewritten*, in Phase 1 — zero behavior change, only import updates.

### D5 — Injectable/`injector.dart` stays (deviation from "register in main.dart")
The repo uses `injectable` codegen + `configureDependencies()` (called from `main.dart:30`). This already implements "register all app services via DI centrally"; translating it to manual `getIt` registration in `main.dart` would add maintenance cost with no benefit. Keep `injector.dart`; note the deviation in AGENTS.md.

## 4. Phase 0 — Trial Run: Library Screen Migration (execute this turn)

Sequential steps, review after each. Commands: `dart run build_runner build --delete-conflicting-outputs`, `dart format .`, `flutter analyze`, `flutter test`.

### Step 1 — Inventory & Dependency Audit (done, see §1-2)

- **Drift queries the screen reads/writes through**: `FicsDao.searchFics` (via `useFicPagination`), `ShelvesDao.getShelfById(...).watchSingleOrNull()`.
- **Drift reactivity**: `tableUpdates` on `fics` + `ficShelves` → debounced paging refresh.
- **Services/actions**: none directly; library is a pure read view. (Sync is background via `AutoSyncService`.)
- **Embedded UI sections**: filter bar (227), filter sheet (168), sort sheet (67), shelf-selection sheet (shared), list items (148), shimmer (69), indicators (57), search field (inline in filter bar), scroll-to-top FAB (inline), sliver list + animations (inline).

### Step 2 — Feature scaffolding

Create: `lib/features/fics/library/{widgets,data,hooks}/`.

### Step 3 — Drift DAO / query isolation

No DAO changes required: `searchFics` and `getShelfById().watchSingleOrNull()` already satisfy the query needs; pagination reactivity already flows through table-update streams. Record this in the plan as verified.

### Step 4 — `use_library_controller.dart`

New hook at `lib/features/fics/library/use_library_controller.dart` implementing the typed-record contract:

```dart
typedef LibraryControllerState = ({
  PagingController<int, Fic> pagingController,
  ValueNotifier<bool> shouldAnimateItems,
  TextEditingController searchController,
  FocusNode searchFocusNode,
  ScrollController scrollController,
  bool showScrollToTop,
  String activeShelfName,
  String? activeShelfIcon,
  Color activeShelfColor,
  FilterState activeFilterState,
  VoidCallback onClearSearch,
  ValueChanged<String> onSearchQueryChanged, // debounce + LibraryRoute(q: ...) navigate
  VoidCallback onOpenFilters,
  VoidCallback onOpenSortOptions,
  VoidCallback onOpenShelfFilter,
  VoidCallback onResetFilters,
  VoidCallback onScrollToTop,
  RefreshCallback onRefresh,
});

LibraryControllerState useLibraryController({required LibraryQuery query});
```

- `LibraryQuery` (new small value object in `data/library_query.dart`) wraps the 12 route params + derived getters (`isDefault`, `searchCriteria`, `filterState`, `sortField`, `sortDirection`) so the screen stays declarative.
- The hook owns: `useFicPagination` (via `hooks/use_fic_pagination.dart`, moved as-is except `pageSize` hoisted to a const), search/focus/scroll controllers, scroll-listener → `showScrollToTop`, `librarySearchFocusRequests` subscription (notifier moves to `library_search_focus.dart`), active-shelf stream mapping (name/icon/color), the three modal callbacks (current `openFilters/openSortOptions/openShelfFilter` logic, incl. `LibraryRoute` re-navigation), debounced (500ms, preserved verbatim from `library_filter_bar.dart:109-128`) `onSearchQueryChanged` navigation, `onResetFilters`.
- Behavior preserves: `searchController.text` sync with incoming `query.q` (replicates `library_screen.dart:116-119`, driven by tab-bar re-navigation), PopScope unfocus, clear button semantics.
- The hook reads `LibraryQuery` through a `useRef` (mirrors `use_fic_pagination`'s `savedCriteria` pattern) so action closures stay stable across rebuilds.
- `LibraryFilterBar` signature becomes `LibraryQuery` + the record's callbacks (no more 12 raw params, dropped in favor of the value object) — this is what keeps the orchestrator <120 lines.
- `LibraryQuery` ctor takes the raw route params; the screen constructs it once in `build`.

### Step 5 — Screen decomposition

```
lib/features/fics/library/
├── library_screen.dart          # orchestrator, <-120 lines: 12 query params + build
├── use_library_controller.dart  # Step 4 hook
├── library_search_focus.dart    # ValueNotifier + requestLibrarySearchFocus() (used by layout.dart)
├── hooks/use_fic_pagination.dart# moved unchanged (internal pagination machinery)
├── data/
│   ├── library_query.dart       # NEW value object (params + derived getters)
│   ├── search_criteria.dart     # moved (+regenerate .freezed)
│   └── filter_state.dart        # moved (+regenerate .freezed)
└── widgets/                     # moved/derived from components/
    ├── library_filter_bar.dart  # shrunk: chips row composition of the below
    ├── library_search_bar.dart  # NEW: search TextField section (extracted)
    ├── library_paged_list.dart  # NEW: PagingListener + PagedSliverList + animations
    ├── library_item.dart
    ├── library_item_shimmer.dart
    ├── library_indicators.dart
    ├── filter_sheet.dart
    ├── filter_chip_grids.dart   # NEW: _StatusGrid/_FicStatusGrid/_WordCountGrid extracted (filter_sheet → ~105 lines)
    └── sort_sheet.dart
```

Widget sections extracted to satisfy the <150-line widget rule: search bar (TextInput + clear + `onChanged` — logic moves to controller, bar is pure presentation), paged list (animations + delegate), filter sheet chip grids. FAB is small enough to stay private in the screen.

Delete `lib/routes/fics/library/` after move.

### Step 6 — Trial run verification

- [ ] `library_screen.dart` < 120 lines
- [ ] No `useEffect`, `StreamSubscription`, or `GetIt.I` inside `library_screen.dart` or its widgets (controller owns them; the moved helper `hooks/use_fic_pagination.dart` keeps its hook-scoped `useEffect`s for paging dispose/debounce cancel/tableUpdates subscription)
- [ ] Drift writes still trigger paging refresh (tableUpdates wiring unchanged)
- [ ] Widget test covers the tableUpdates → debounced-refresh path with the in-memory DB harness (`test/routes/library_route_test.dart`) — add it if not present today
- [ ] Pull-to-refresh still calls `pagingController.refresh()`
- [ ] `flutter analyze` clean, `flutter test` green

Touch points **outside** the feature (all mechanical import updates, no logic):

- `lib/routes/layout.dart` — imports `library_screen.dart` at line 8 but only uses `requestLibrarySearchFocus()` at line 104; repoint to `features/fics/library/library_search_focus.dart`
- `lib/database/fics_dao.dart:11` — imports `routes/fics/library/models/search_criteria.dart`; repoint to `features/fics/library/data/search_criteria.dart` (no logic change — Step 3's "no DAO changes" holds for logic, queries, and tests; the import path moves)
- `lib/router.gr.dart` — regenerated (the 12-param `LibraryRoute` shape is unchanged; `@RoutePage` travels with the class)
- `test/routes/library_route_test.dart`, `test/routes/support/route_test_harness.dart` (screen + `LibraryItem` imports)
- `test/database/fics_dao_test.dart`, `test/models/filter_and_search_models_test.dart` (search_criteria/filter_state imports)

## 5. Full Migration Plan (post-trial, one feature per turn)

| Phase | Turn | Scope | Key tasks | Verify |
| --- | --- | --- | --- | --- |
| 1a | core foundation (mechanical) | `git mv lib/database lib/core/database`; `git mv lib/utils lib/core/utils`; `themes.dart` → `lib/core/theme/` | Update imports in lib/ + test/ (~75 files — `database/*` imported by 48, `utils/*` by 61, overlapping); **must rerun `build_runner`** (`injector.config.dart:24-25` imports `utils/error_reporter.dart` + `utils/settings.dart`) | analyze + full test |
| 1b | components triage | `lib/components/` → `lib/core/widgets/` (+ `domain/` subfolder), incl. its `custom/`, `fields/`, `filter/` subfolders | Each widget judged: generic atom vs cross-feature domain vs feature-only (feature-only move in Phase 2 with their screens) | analyze + full test |
| 1c | models triage | `lib/models/`: Supabase DTOs + enums + converters → `lib/core/network/dto/`; `milestone.dart` (includes `MilestoneStats` projection) → `features/milestones/` (DAO keeps importing it, matching the `SearchCriteria` pattern) | Update imports; regenerate freezed/json | analyze + tests |
| 2 | secondary screens | one turn each: `fics/details`, `fics/edit` (**incl. `AddScreen`, which extends `EditScreen` at `edit_screen.dart:311`**), `fics/trash`, `settings`, `dashboard`, `milestones`, `shelves`, `auth` | Established controller-hook pattern; screens <150 lines; widget extraction (settings' 542-line screen needs a decomposition outline like Step 5's) | per-feature checklist |
| 3 | routes & cleanup | `lib/router.dart` → `lib/routes/router.dart`; delete emptied `lib/routes/fics/*`, `lib/components/`, `lib/models/`; update AGENTS.md structure section | Import sweep; regenerate router | analyze + tests |
| 4 | verification | Full `flutter analyze` + `flutter test`; optional `flutter build web`; AGENTS.md conventions sync (widget rules, folder map, controller contract) | regression report | all green |

Spec deviations carried through all phases:

- `core/widgets` hosts generic atoms **and** cross-feature domain widgets (`domain/` subfolder) — D4.
- Services stay in `lib/services/` (already spec-compliant).
- `injector.dart` (injectable codegen) kept — D5.
- State paradigms: only flutter_hooks + Drift streams + `ValueNotifier` in `SettingsService`. No Provider/Riverpod/Bloc ever.
- Database tables/migrations/schemaVersion untouched ("do not break existing database migrations").
- `AutoSyncService` / `SyncService` behavior unchanged (background sync writes to Drift → UI re-renders via table streams/updates).

## 6. Rules of Engagement

1. One feature migration per turn; pause for review; provide `git diff --stat` summary + verification status.
2. Never create god widgets: any extracted widget >150 lines gets split further.
3. Never hand-edit generated files (`router.gr.dart`, `injector.config.dart`, `*.g.dart`); regenerate via build_runner.
4. Do not change Drift schema/migration contracts; do not change sync semantics.
5. Match existing style: HookWidget, `useStream`, shorthand static access, `.alphaPercent`, design tokens from `core/utils/design_tokens.dart`.
6. Update AGENTS.md structure doc as parts land (Phase 3 step includes full sync).
7. Accepted cross-import pattern (do not relitigate): persistence/integration layers may import feature-local model types — `lib/database/fics_dao.dart → features/fics/library/data/search_criteria.dart` today; the same direction applies to `milestone.dart → features/milestones/`. Record that AGENTS.md documents this convention.

## 7. Open Questions (answered by the reviewer; open to user override)

- **Q1 (D1):** Confirm `features/fics/library` (nested domain) vs flat `features/library`.
- **Q2 (D2):** Confirm keeping pagination (`PagingController`) rather than literal full-list `watch()` streams.
- **Q3 (D4):** Confirm `lib/core/widgets/` + `domain/` subfolder as the single shared-widget home.
- **Q4:** Library's `filter_sheet.dart` / `sort_sheet.dart` are imported only by `library_screen.dart` (verified) → safe to become library-feature widgets. Note `lib/components/date_filter_sheet.dart` + `date_preset_selector.dart` stay cross-feature (used by library FilterSheet + dashboard) → belong in `core/widgets/domain/` in Phase 1b.
- **Q5:** Phase 1 split into 1a/1b/1c as three turns (recommended) or one mega-turn.
