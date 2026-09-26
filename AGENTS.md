---
description: FicShelf Project Guidelines and Context
---

# AGENTS.md - FicShelf

This file is the working map for agents in the FicShelf repo. It summarizes the current stack, code layout, and conventions visible in the codebase so changes stay aligned with how the app is already built.

## Project Overview

FicShelf is a Flutter app for tracking and organizing fanfiction. It is offline-first, stores data locally with Drift/SQLite, and syncs user data to Supabase when the active user is online.

Core product flows in the current app:

- Library browsing, filtering, sorting, and pagination
- Fic creation and editing from manual entry or URL metadata lookup
- Shelves, dashboard stats, milestones, and trash recovery
- Offline and online auth flows, including biometric gating
- Local-first persistence with Supabase reconciliation

## Tech Stack

- Framework: Flutter with Dart SDK `^3.13.1`
- State and lifecycle: `flutter_hooks`
- Routing: `auto_route`
- Dependency injection: `get_it` and `injectable`
- Local database: `drift`, `drift_flutter`, SQLite
- Local settings/storage: `shared_preferences`
- Backend and auth: `supabase_flutter`, `local_auth`
- Networking: `dio` with `dio_smart_retry`, `http`, `ficfetch` (direct + proxy clients backed by `curl_impersonate_dart` on IO and `BrowserClient` on web)
- Connectivity: `internet_connection_checker_plus`
- Styling and UI helpers: `material_3_expressive` (M3E component set), `material_ui` (official Material library — `package:flutter/material.dart` imports map to `material_ui`), `awesome_extensions`, `google_fonts` (only inside `FicCover` custom-font painters), `system_theme` (no longer used in theming)
  - `material_3_expressive` resolves to a **local checkout** at
    `~/Development/material_3_expressive` (path dependency), tracking
    upstream 1.1.3 (merged; `upstream` remote = `paadevelopments/material_3_expressive`).
    It carries FicShelf-specific contributions that are **not** upstream:
    `M3ETextFormField` (form wrapper with a cursor-safe controller mutex),
    toolbar `labelMode` (`.activeOnly` / `.always` / `.selectedIcon`) +
    per-action `color`/inline destructive styling, and range-calendar month
    anchoring (opens on the selected start date or the current month, not
    `firstDate`). Re-apply these on every upstream merge — they are carried
    in the fork, not in upstream. Changes to those behaviors happen in the
    package repo, not the app. The overlay snackbar
    (`core/widgets/m3e_snackbars_ex/`) remains app-local by decision — a
    dedicated download UI will replace it later.
- Animation and motion: `flutter_animate`, `animations`, `fade_shimmer`
- File and share integrations: `file_picker`, `file_saver`, `share_handler`, `share_plus`
- Utilities: `intl`, `uuid`, `legalize`, `crypto`, `auto_size_text`, `flutter_scatter`, `flutter_dotenv` for env configuration, `marionette_flutter` for debug probing

Code generation currently drives several parts of the app:

- `auto_route_generator` for routes
- `injectable_generator` for DI wiring
- `drift_dev` for database code
- `freezed` / `json_serializable` for model codegen
- `build_runner` for generation orchestration

## Repository Structure

Top-level folders that matter for application work:

- `lib/`: application source
- `test/`: unit and widget tests
- `supabase/migrations/`: backend schema and migration history
- `tool/`: project scripts such as Cloudflare Pages deployment
- `docs/`: supporting project assets and documentation

Important app folders under `lib/`:

- `lib/main.dart`: app bootstrap, env loading, Supabase init, DI setup, app root
- `lib/core/`: shared, feature-independent code
  - `lib/core/database/`: Drift database, tables, DAOs, and generated files
  - `lib/core/network/`: Supabase DTOs, enums, converters, and the shared FicFetch `meta.dart` model (in `dto/`); the conditional-import ficfetch client factories (`ficfetch_http_client_io.dart` / `_web.dart`)
  - `lib/core/domain/`: pure, I/O-free domain logic (`sync_reconciler.dart`: LWW reconciliation)
  - `lib/core/theme/`: Material theme setup (`themes.dart`)
  - `lib/core/utils/`: design tokens, notifications, error reporting, settings, shelf icon/color helpers, download models (`downloads.dart`: `DownloadedFic`, `FicFileSaver`, `platformFileSave`)
  - `lib/core/widgets/`: generic shared widgets; `domain/` subfolder holds cross-feature domain widgets (e.g. `add_dialog.dart`, `shelf_edit_dialog.dart`, `celebration_overlay.dart`); `fields/` holds reusable form fields
- `lib/features/`: feature-first folders; each feature holds its screen(s), a `use_<feature>_controller.dart`, and `widgets/`
  - `lib/features/auth/`: login, register, logout, biometrics
  - `lib/features/dashboard/`: dashboard, discovery, stats widgets
  - `lib/features/library/`, `features/details/`, `features/edit/`, `features/trash/`: fic library browsing, details, editing, and trash
  - `lib/features/milestones/`: milestone tracking (thresholds, stats, and the SharedPreferences-backed `milestone_service.dart`, used only by this feature)
  - `lib/features/settings/`: settings, about, shelf editing
  - `lib/features/shelves/`: shelf browsing and management
- `lib/routes/`: routing and app shell
  - `lib/routes/router.dart`: AutoRoute configuration and auth guard; generated at `lib/routes/router.gr.dart`
  - `lib/routes/layout.dart`: tab-shell `LayoutScreen`
- `lib/services/`: integration services — sync, trash (permanent deletes with remote mirroring), metadata/epub fetching, BookFusion uploads, connectivity, user/session. Pure sync logic lives in `core/domain/sync_reconciler.dart`; Supabase transport for sync lives in `services/sync_remote.dart`; feature-scoped state lives with its feature (e.g. `features/milestones/milestone_service.dart`)
- `lib/injector.dart`: `injectable`/`getIt` DI configuration (codegen kept instead of manual registration; generated at `lib/injector.config.dart`)

Important test folders under `test/`:

- `test/database/`: DAO and import/export coverage
- `test/features/`: feature-scoped unit coverage (e.g. `milestones/` for the milestone service)
- `test/models/`: model serialization and helper logic
- `test/routes/`: widget and navigation tests by screen
- `test/services/`: sync, auth, connectivity, metadata, and settings tests
- `test/support/`: shared harnesses and test setup helpers
- `test/utils/`: utility coverage

## Architecture Notes

- The app uses feature-oriented folders. Screen files live near their feature-specific components, hooks, and models.
- Persistence and integration layers may import feature-local model types (e.g. `core/database/fics_dao.dart` → `features/library/data/search_criteria.dart`, `core/database` → `features/milestones/milestone.dart`); the reverse direction is not allowed.
- Database access is routed through Drift DAOs, not ad hoc SQL in screens.
- Services own integration logic such as sync, metadata fetching, connectivity, and user state. Haptics are inlined via `HapticFeedback` where platform-specific feedback is needed and require no service.
- DI is centralized through `getIt` and `injectable` (generated in `lib/injector.dart`, wired as `configureDependencies()`).
- Routing is centralized through `AppRouter` and guarded with `AuthGuard`.
- Sync is local-first: local Drift state remains authoritative for UI, and reconciliation with Supabase happens in services. The LWW reconciliation logic is pure and lives in `core/domain/sync_reconciler.dart`; Supabase transport (table names, DTO mapping both ways, empty-push short-circuit) lives in `SyncRemote`; permanent deletes with remote mirroring live in `TrashService`. `SyncService` itself stays orchestration-only — sequencing, the apply transaction, fencing, and UI state.
- In-flight syncs are fenced: logout and online account switches call `SyncService.abortInFlightSync()` before wiping local data; the auto-sync policy ("online user && connected") is owned solely by `ConnectionService`.
- The registered `Dio` (with `dio_smart_retry` interceptor) is the shared HTTP client: `BookFusionService` and epub downloads (`MetadataService`, base URL from `FICHUB_BASE_URL`, default `https://fichub.net`) both use it. A separate `http.Client` registration backs `FicfetchClient` (curl/proxy-backed, `createFicfetchHttpClient`).
- State paradigms are limited to `flutter_hooks` controllers, Drift streams, and `ValueNotifier` (used by `Settings` and by service status fields such as `isSyncing`/`lastSyncAt`/`isRunning`/`isConnected`). No Provider, Riverpod, or Bloc.

## Screen and Controller Contract (features)

- Screens are thin `HookWidget`s (<120-150 lines) that only compose widgets and call into a controller.
- Controllers live in `use_<feature>_controller.dart`, written as a hook function returning a typed record (or small typed class), and own all state, streams, and side effects (timers, validators, submit logic, navigation).
- Screens and widgets must not use `useEffect` or manage `StreamSubscription`s; move that into the feature controller or a small hook-scoped helper. Consuming a Drift stream from a widget is fine via `useStream`, which owns the subscription and disposes it.
- `getIt` in a screen or widget is limited to stateless helpers and DAOs. Allowed: `ErrorReporter`, the pure utilities in `core/utils/` (`design_tokens.dart`, `shelf_colors.dart`, `shelf_icons.dart`, `date_preset.dart`), and `FicsDao` / `ShelvesDao` — a DAO is a query surface, and threading it in as a prop only adds call-site churn. Not allowed: any service that owns a lifecycle or session state (`SyncService`, `UserService`, `ConnectionService`, `AutoSyncService`, `Settings`, `TrashService`, `MetadataService`, `BookFusionService`). Those subscribe to events, mutate global state, or must be torn down, so they are resolved by the feature controller and passed down.
- Shared widgets are indexed by `core/widgets/`, with cross-feature domain widgets under `core/widgets/domain/`. A widget imported by multiple features lives in `core/`; a widget imported by exactly one feature lives inside that feature folder (e.g. `features/library/widgets/`); a widget used by a screen from a different feature is data-driven via props (no matching-rule get_it).

## Coding Conventions

These conventions are not theoretical. They are already visible throughout the repo and new code should match them.

### Flutter and UI

- Prefer `HookWidget` for stateful UI instead of `StatefulWidget` where hooks make the code simpler.
- Prefer `useStream()` over `StreamBuilder`.
- Prefer extension-based composition from `awesome_extensions` instead of verbose wrapper widgets when practical.
- Prefer repo design tokens from `core/utils/design_tokens.dart` for spacing, radius, and type scale.
- The M3E design system in `core/theme/themes.dart` is the baseline visual language: theme data from `M3EThemeData` (seed `0xFF00306B`, `autoTheming`, `dynamicColoring`), components from `package:material_3_expressive`. Do not mix M3E components with raw `material_ui`/Flutter Material components on the same surface.
- M3E's `M3EBottomSheet`/`M3EDialog` build their chrome on plain `Container`s — their content has **no `Material` ancestor**, so bare text falls back to the debug `DefaultTextStyle` (yellow double-underline). Wrap every sheet/dialog subtree in `M3ESurface` from `core/widgets/m3e_surfaces.dart` (a transparent `Material`). Check any new M3E surface child for this before handoff.
- Use `.alphaPercent(...)` for color transparency. Do not introduce `.withAlpha(...)` or `.withValues(alpha: ...)`.
- Keep Material 3 behavior and existing theme patterns intact unless the task is explicitly a design change.

### Dart Style

- Match the repo's shorthand style enabled by `prefer_shorthands`.
- Existing code uses shorthand static member access such as `.light`, `.dark`, `.material`, `.parse`, `.none`, `.zero`, `const .symmetric(...)`, and `mode: .insertOrReplace`.
- Keep that style consistent in touched files rather than mixing shorthand and long-form static references.
- Prefer small immutable helper classes and value objects over sprawling utility files.

### Routing and Navigation

- Define screens with `@RoutePage()`.
- Keep route declarations centralized in `lib/routes/router.dart`.
- Use typed generated routes from `lib/routes/router.gr.dart`.
- Preserve auth gating behavior in `AuthGuard` when changing app entry or auth flows.
- Route/query-parameter driven screens should continue using AutoRoute annotations like `@QueryParam`.

### Database and Persistence

- Add or update tables and DAOs under `lib/core/database/`.
- Keep schema changes explicit through `schemaVersion` and `MigrationStrategy`.
- Prefer DAO methods for reads and writes instead of duplicating query logic in UI or services.
- Preserve UTC handling for persisted timestamps.
- Soft deletion is a real app pattern. Many flows use `isDeleted` tombstones rather than hard deletes.

### Services and DI

- Register app services through `injectable` and `getIt`.
- The repo favors `@singleton` services plus `@factoryMethod` async constructors where initialization is required.
- Keep integration concerns in services, not screens.
- Reuse existing service boundaries before adding new ones.

### Platform and Integration Checks

- Avoid casual platform branching in generic UI.
- Platform checks are acceptable where the integration is inherently platform-specific, such as share intents, file saving, or connectivity probes.
- Prefer existing abstraction points like adapters or helper services when adding platform-specific behavior.

## Generated Files

Do not hand-edit generated outputs unless the task explicitly requires it.

- `lib/routes/router.gr.dart`
- `lib/injector.config.dart`
- `lib/core/database/*.g.dart`
- `lib/**/*.freezed.dart` / generated `json_serializable` outputs

When source annotations change, regenerate with:

```bash
dart run build_runner build --delete-conflicting-outputs
```

## Testing Conventions

- Use `flutter_test` for unit and widget tests.
- Use `mockito` where mocking is needed.
- Use `mock_supabase_http_client` for Supabase-backed service tests.
- Reuse the harnesses in `test/support/` rather than rebuilding DI and database setup from scratch.
- Prefer in-memory Drift databases in tests.
- Keep route behavior covered with widget tests when changing screens, navigation, or auth gating.

## Working Rules For Agents

- Check for existing abstractions before adding new patterns.
- Match the style of the file you are editing first, then the wider repo.
- Do not replace hook-based patterns with builders or heavier widget structures.
- Do not introduce alternate transparency or spacing conventions.
- Do not bypass DAOs or services for convenience.
- Run formatting, tests, and code generation when your changes require them.

## Useful Commands

```bash
flutter pub get
dart run build_runner build --delete-conflicting-outputs
dart format .
flutter analyze
flutter test
```

For web deployment, the repo includes:

```bash
./tool/deploy_cloudflare_pages.sh <project-name> [branch-name]
```
