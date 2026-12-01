# FicShelf Developer Guide

Setup, code generation, tests, repo conventions, and deployment.

---

## Table of Contents

- [Repository Layout](#repository-layout)
- [Tech Stack](#tech-stack)
- [Prerequisites](#prerequisites)
- [Local Setup](#local-setup)
- [Environment Configuration](#environment-configuration)
- [Running the App](#running-the-app)
- [Testing, Linting & Guardrails](#testing-linting--guardrails)
- [Database & Supabase](#database--supabase)
- [Icons & Assets](#icons--assets)
- [Building & Deployment](#building--deployment)
- [Architecture & Subsystem Docs](#architecture--subsystem-docs)

---

## Repository Layout

FicShelf is a **Dart Pub Workspace** containing the Flutter client application and the `ficfetch` scraping library/proxy server:

```text
ficshelf/
├── lib/
│   ├── bootstrap.dart        # Environment checks, Supabase init, DI setup
│   ├── main.dart             # App entrypoint, Marionette debug hooks, share handler
│   ├── router.dart           # AutoRoute configuration (router.gr.dart generated)
│   ├── injector.dart         # GetIt / Injectable setup (injector.config.dart generated)
│   ├── core/
│   │   ├── database/         # Drift database, tables, DAOs, migrations
│   │   ├── domain/           # Domain models & helpers
│   │   ├── navigation/       # Shell navigation, cover hero transitions, query state
│   │   ├── network/          # Platform-conditional ficfetch HTTP/proxy clients
│   │   ├── theme/            # Material 3 Expressive theme configuration
│   │   ├── utils/            # Settings, design tokens, notifications, error handling
│   │   └── widgets/          # Shared UI components & procedural fic cover renderer
│   ├── features/             # Feature modules (auth, dashboard, details, download,
│   │                         # edit, library, milestones, refresh, settings, shelves, trash)
│   └── services/             # Application services (sync, metadata, refresh, BookFusion, updates)
├── packages/
│   └── ficfetch/             # Scraping library, CLI, and CORS/FFN proxy server
│       ├── bin/              # CLI (ficfetch.dart) and HTTP proxy (server.dart)
│       ├── deploy/           # Dockerfile, docker-compose.yml, Caddyfile
│       ├── docs/specs/       # AO3 & FFN app API protocol specs
│       ├── lib/              # Scrapers (AO3, FFN, SIYE, FicHub) & EPUB 3 builder
│       └── test/             # Offline fixture-based scraper tests
├── supabase/
│   └── migrations/           # PostgreSQL migrations for cloud sync tables & backfills
├── test/                     # Flutter unit, database, and widget tests
├── tool/                     # Git hooks, design token checker, icon generator, CF deploy script
├── web/                      # PWA manifest, COOP/COEP _headers, SPA _redirects, Wasm assets
└── docs/                     # Integration specs, screenshots, and this guide
```

---

## Tech Stack

- **SDK**: Dart `^3.13.1` / Flutter (stable channel)
- **Local Persistence**: `drift` + `drift_flutter` (SQLite on native; `sqlite3.wasm` + `drift_worker.dart.js` on web)
- **Backend Sync & Auth**: `supabase_flutter`
- **State & Lifecycle**: `flutter_hooks`
- **Navigation**: `auto_route`
- **Dependency Injection**: `get_it` + `injectable`
- **Design System**: [`material_3_expressive`](https://github.com/ficshelf-app/material_3_expressive) (forked) + `material_ui`
- **Scraping & TLS Fingerprinting**: `ficfetch` + [`curl_impersonate_dart`](https://github.com/ficshelf-app/curl_impersonate_dart)
- **Background Tasks & Security**: `workmanager`, `flutter_local_notifications`, `flutter_secure_storage`, `local_auth`
- **Debug Automation**: `marionette_flutter` (wired in `kDebugMode` via `MarionetteBinding`)

---

## Prerequisites

- **[Flutter SDK](https://docs.flutter.dev/get-started/install)** (stable channel with Dart `^3.13.1`)
- A **[Supabase](https://supabase.com/)** project (for auth and cloud sync)
- **Optional**:
  - **ImageMagick** (`magick`) — only needed when regenerating app icons via `tool/generate_icons.sh`
  - **Node.js / `npx`** — for deploying web builds with Cloudflare `wrangler`
  - **Docker / Docker Compose** — for self-hosting the `ficfetch-server` proxy

---

## Local Setup

1. **Clone the repository**
   ```bash
   git clone https://github.com/ficshelf-app/ficshelf.git
   cd ficshelf
   ```

2. **Install dependencies**
   ```bash
   flutter pub get
   ```

3. **Install Git hooks**
   ```bash
   ./tool/setup_hooks.sh
   ```
   This sets `git config core.hooksPath tool/git_hooks` and installs:
   - `pre-commit`: runs `dart format` on staged `.dart` files, `dart analyze`, and `./tool/check_design_tokens.sh`.
   - `commit-msg`: enforces Conventional Commits (`<type>(<scope>): <subject>`) in imperative mood.

4. **Run code generation**
   FicShelf generates files for Drift (`*.g.dart`), AutoRoute (`router.gr.dart`), Injectable (`injector.config.dart`), Freezed (`*.freezed.dart`), and JSON serialization:
   ```bash
   dart run build_runner build --delete-conflicting-outputs
   ```

---

## Environment Configuration

FicShelf reads compile-time environment values using `String.fromEnvironment`—`.env` is **never** bundled as an asset.

Create a `.env` file in the repository root (already gitignored):

```env
SUPABASE_URL=https://your-project.supabase.co
SUPABASE_ANON_KEY=your_supabase_anon_key
# Optional overrides:
# FICFETCH_PROXY_URL=https://api.ficshelf.app
# APP_VERSION=1.5.2
```

| Variable | Required | Default | Purpose |
| --- | --- | --- | --- |
| `SUPABASE_URL` | Yes | — | Supabase project URL (`lib/bootstrap.dart`) |
| `SUPABASE_ANON_KEY` | Yes | — | Supabase anon/publishable key (`lib/bootstrap.dart`) |
| `FICFETCH_PROXY_URL` | No | `https://api.ficshelf.app` | Base URL for `FicfetchProxyClient` and web FFN relay |
| `APP_VERSION` | No | `1.5.2` | Version string shown in Settings → About and User-Agent headers |

> [!WARNING]
> Always pass `--dart-define-from-file=.env` to `flutter run` and `flutter build`. Without it, app startup throws:
> `Missing required environment value: SUPABASE_URL`.
>
> Because compile-time defines are embedded in client binaries (and are publicly readable in web bundles), **never** place server-side secrets in `.env`.

`.vscode/launch.json` already configures `--dart-define-from-file=.env` for debug and profile launches.

---

## Running the App

### Mobile / Desktop

```bash
flutter run --dart-define-from-file=.env
```

### Web / PWA

```bash
flutter run -d chrome --dart-define-from-file=.env
```

When serving a production web build, note that `web/_headers` sets:
- `Cross-Origin-Opener-Policy: same-origin`
- `Cross-Origin-Embedder-Policy: credentialless`

`sqlite3.wasm` and `drift_worker.dart.js` need these headers. `web/_redirects` rewrites unknown paths (`/* /index.html 200`) so deep links keep working on refresh.

### `ficfetch` CLI & Proxy Server

```bash
# Run CLI metadata fetch from workspace root
dart run ficfetch https://archiveofourown.org/works/16957743

# Self-host the CORS + FFN tunnel proxy with Docker & Caddy
cd packages/ficfetch/deploy
docker compose up -d --build
```

See [`packages/ficfetch/README.md`](../packages/ficfetch/README.md) for full CLI flags, exit codes, and library documentation.

---

## Testing, Linting & Guardrails

### Running Tests

`flutter test` does **not** call `bootstrapCore`, so no `.env` is required to run the test suite. Both `dart_test.yaml` and `packages/ficfetch/dart_test.yaml` set short timeouts so hung widget tests fail fast.

```bash
# Run FicShelf Flutter app & widget tests
flutter test

# Run FicFetch parser & scraper tests (uses offline HTML fixtures)
dart test packages/ficfetch/test
```

### Static Analysis & Formatting

Linting builds on `very_good_analysis` (`analysis_options.yaml`) with `strict-casts`, `strict-inference`, `strict-raw-types`, and a 100-character formatter page width:

```bash
dart format lib test
dart analyze
```

### Design Token Enforcement

`./tool/check_design_tokens.sh` runs on every commit and rejects:
- `.withValues` / `.withOpacity` / `.withAlpha` (use `.alphaPercent`)
- Direct `Colors.*` references outside `Colors.transparent` (use `M3ETheme.of(context).colorScheme`)
- Classic Material widgets (`AppBar`, `TextButton`, `ElevatedButton`, `IconButton`, `TextField`, `showDatePicker`, `showModalBottomSheet`, `Divider`, non-M3E wavy progress indicators)
- Classic `Icons.*` (use `M3EIcons.*`)
- Raw spacing/radius/icon-size literals instead of `AppSpacing`, `AppRadius`, and `AppIconSize`

If a genuine exception is needed, append `// design-ok: <reason>` on the same or preceding line.

---

## Database & Supabase

### Local Drift Schema

Defined in [`lib/core/database/database.dart`](../lib/core/database/database.dart) (currently `schemaVersion => 7`):
- `Fics`, `Shelves`, `FicShelves`, `MilestoneUnlocks`, `FicRefreshStates`, `PurgedFics`
- Cover fonts (`EBGaramond`) are bundled in `pubspec.yaml`, so covers render offline and in tests.

If you change any Drift table or DAO, re-run `build_runner`:
```bash
dart run build_runner build --delete-conflicting-outputs
```

### Supabase Schema Migrations

SQL migrations live in [`supabase/migrations/`](../supabase/migrations/) and cover `fics`, `shelves`/`fic_shelves`, `milestone_unlocks`, `purged_fics`, and `pairings` backfills. Apply them to your Supabase project using the Supabase CLI (`supabase db push` or via the SQL editor).

---

## Icons & Assets

App icons are generated from [`assets/icon/icon.svg`](../assets/icon/icon.svg):

```bash
./tool/generate_icons.sh
```

This requires ImageMagick (`magick`) and regenerates:
- iOS `AppIcon.appiconset` sizes
- Web favicons, `apple-touch-icon.png`, standard and maskable PWA icons
- Android `mipmap-*` rounded launcher PNGs

> [!NOTE]
> The Android adaptive icon foreground (`android/app/src/main/res/drawable/ic_launcher_foreground.xml`) is hand-authored vector XML—keep it in sync manually when updating `assets/icon/icon.svg`.

---

## Building & Deployment

### Android APK (Local & Device Updates)

```bash
flutter build apk --release --dart-define-from-file=.env
```

When updating an existing install on a physical device, **never** run `flutter install` or `adb uninstall` (which wipe local SQLite app data). Always update in place:

```bash
adb -s <device> install -r build/app/outputs/flutter-apk/app-release.apk
```

### Web Deployment (Cloudflare Pages)

Build with `--wasm` and deploy `build/web` via Wrangler using [`tool/deploy_cloudflare_pages.sh`](../tool/deploy_cloudflare_pages.sh):

```bash
# Production deployment (reads .env or SUPABASE_URL / SUPABASE_ANON_KEY env vars)
./tool/deploy_cloudflare_pages.sh <pages-project-name>

# Preview branch deployment
./tool/deploy_cloudflare_pages.sh <pages-project-name> <branch-name>
```

### CI / Release Pipeline

[`.github/workflows/release.yml`](../.github/workflows/release.yml) runs on published GitHub Releases (or manual `workflow_dispatch`):
1. **`build-apk`**: Builds a signed release APK (`ficshelf-<version>.apk`) using repository secrets (`ANDROID_KEYSTORE_*`, `SUPABASE_*`, optional `FICFETCH_PROXY_URL`) and attaches it to the GitHub Release.
2. **`deploy-web`**: Builds the release Wasm web bundle and deploys it to Cloudflare Pages.

[`.github/workflows/deploy-proxy.yml`](../.github/workflows/deploy-proxy.yml) builds the `ficfetch` proxy image for `linux/arm64`, pushes it to GHCR, and deploys it to CapRover. It runs on pushes to `main` that touch `packages/ficfetch/` (or manually) and needs the secrets `CAPROVER_SERVER`, `CAPROVER_APP_NAME` and `CAPROVER_APP_TOKEN`.

---

## Architecture & Subsystem Docs

- **Agent & Repo Standards**: [`AGENTS.md`](../AGENTS.md)
- **Design Tokens & M3E Guidelines**: [`DESIGN.md`](../DESIGN.md)
- **Product Overview & Principles**: [`PRODUCT.md`](../PRODUCT.md)
- **BookFusion API Lifecycle**: [`docs/integrations/bookfusion.md`](integrations/bookfusion.md)
- **AO3 Auth & Scraping**: [`docs/integrations/ao3.md`](integrations/ao3.md) & [`packages/ficfetch/docs/specs/ao3.md`](../packages/ficfetch/docs/specs/ao3.md)
- **FFN App API & Tunnel**: [`docs/integrations/ffn.md`](integrations/ffn.md) & [`packages/ficfetch/docs/specs/ffn_app_api.md`](../packages/ficfetch/docs/specs/ffn_app_api.md)
- **FicFetch Scraper Package**: [`packages/ficfetch/README.md`](../packages/ficfetch/README.md)
