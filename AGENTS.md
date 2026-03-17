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

- Framework: Flutter with Dart SDK `^3.10.3`
- State and lifecycle: `flutter_hooks`
- Routing: `auto_route`
- Dependency injection: `get_it` and `injectable`
- Local database: `drift`, `drift_flutter`, SQLite
- Local settings/storage: `shared_preferences`
- Backend and auth: `supabase_flutter`, `local_auth`
- Networking: `dio` with `dio_smart_retry`
- Connectivity: `internet_connection_checker_plus`
- Styling and UI helpers: `awesome_extensions`, `google_fonts`, `system_theme`
- Animation and motion: `flutter_animate`, `animations`, `fade_shimmer`
- File and share integrations: `file_picker`, `file_saver`, `share_handler`, `share_plus`
- Utilities: `intl`, `uuid`, `legalize`, `auto_size_text`, `flutter_scatter`

Code generation currently drives several parts of the app:

- `auto_route_generator` for routes
- `injectable_generator` for DI wiring
- `drift_dev` for database code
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
- `lib/router.dart`: AutoRoute configuration and auth guard
- `lib/components/`: shared widgets
- `lib/components/custom/`: custom navigation, dialogs, filter sheets, dock UI
- `lib/components/fields/`: reusable form fields and input widgets
- `lib/components/filter/`: reusable filter UI sections
- `lib/database/`: Drift database, tables, DAOs, and generated files
- `lib/hooks/`: reusable hooks
- `lib/models/`: app models, enums, and Supabase mapping models
- `lib/routes/`: screen-level feature folders
- `lib/routes/auth/`: login, register, logout, biometrics
- `lib/routes/dashboard/`: dashboard, discovery, milestones, stats widgets
- `lib/routes/fics/`: fic details, edit flow, library, trash
- `lib/routes/settings/`: settings, about, shelf editing
- `lib/routes/shelves/`: shelf browsing and management
- `lib/services/`: sync, metadata fetching, connectivity, user, milestones, haptics
- `lib/utils/`: design tokens, notifications, settings, shelf icon/color helpers

Important test folders under `test/`:

- `test/database/`: DAO and import/export coverage
- `test/models/`: model serialization and helper logic
- `test/routes/`: widget and navigation tests by screen
- `test/services/`: sync, auth, connectivity, metadata, and settings tests
- `test/support/`: shared harnesses and test setup helpers
- `test/utils/`: utility coverage

## Architecture Notes

- The app uses feature-oriented route folders. Screen files live near their feature-specific components, hooks, and models.
- Database access is routed through Drift DAOs, not ad hoc SQL in screens.
- Services own integration logic such as sync, metadata fetching, connectivity, haptics, and user state.
- DI is centralized through `getIt` and `injectable`.
- Routing is centralized through `AppRouter` and guarded with `AuthGuard`.
- Sync is local-first: local Drift state remains authoritative for UI, and reconciliation with Supabase happens in services.

## Coding Conventions

These conventions are not theoretical. They are already visible throughout the repo and new code should match them.

### Flutter and UI

- Prefer `HookWidget` for stateful UI instead of `StatefulWidget` where hooks make the code simpler.
- Prefer `useStream()` over `StreamBuilder`.
- Prefer extension-based composition from `awesome_extensions` instead of verbose wrapper widgets when practical.
- Prefer repo design tokens from `lib/utils/design_tokens.dart` for spacing, radius, and type scale.
- Use `GoogleFonts.interTextTheme(...)` and the theme setup in `lib/themes.dart` as the baseline visual language.
- Use `.alphaPercent(...)` for color transparency. Do not introduce `.withAlpha(...)` or `.withValues(alpha: ...)`.
- Keep Material 3 behavior and existing theme patterns intact unless the task is explicitly a design change.

### Dart Style

- Match the repo's shorthand style enabled by `prefer_shorthands`.
- Existing code uses shorthand static member access such as `.light`, `.dark`, `.material`, `.parse`, `.none`, `.zero`, `const .symmetric(...)`, and `mode: .insertOrReplace`.
- Keep that style consistent in touched files rather than mixing shorthand and long-form static references.
- Prefer small immutable helper classes and value objects over sprawling utility files.

### Routing and Navigation

- Define screens with `@RoutePage()`.
- Keep route declarations centralized in `lib/router.dart`.
- Use typed generated routes from `lib/router.gr.dart`.
- Preserve auth gating behavior in `AuthGuard` when changing app entry or auth flows.
- Route/query-parameter driven screens should continue using AutoRoute annotations like `@QueryParam`.

### Database and Persistence

- Add or update tables and DAOs under `lib/database/`.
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

- `lib/router.gr.dart`
- `lib/injector.config.dart`
- `lib/database/*.g.dart`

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
