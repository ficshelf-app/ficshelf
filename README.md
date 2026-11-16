# 📚 FicShelf

[![Flutter Build](https://img.shields.io/badge/Flutter-^3.10.3-blue.svg?logo=flutter)](https://flutter.dev)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)

> A beautiful, offline-first Flutter application to track, organize, and manage your fanfiction library across devices.

![App Screenshot Placeholder](docs/assets/banner_placeholder.png) <!-- Add a nice banner image of the app here later -->

---

## ✨ Features

- **📖 Unified Tracking:** Keep all your favorite fanfictions in one easily accessible library.
- **⚡ Quick URL Adding:** Paste a URL to instantly add a fiction to your shelf, or populate details manually via our modern modal interface.
- **🗂️ Shelf Organization:** Sort and filter your fictions into completely custom shelves.
- **💾 Offline-First Architecture:** Built on top of `drift` (SQLite), your app works blazing fast, entirely offline.
- **☁️ Cloud Sync (Supabase):** Automatically sync your library across devices securely.
- **🎨 Modern, Aesthetic UI:** Experience smooth animations, dynamic theming (`system_theme`), and a clean layout powered by `flutter_hooks`.

---

## 🛠️ Tech Stack

FicShelf is built utilizing modern Flutter architecture principles perfectly suited for 2025:

- **Framework:** [Flutter](https://flutter.dev/) (SDK ^3.10.3)
- **Metadata Scraping:** [`ficfetch`](packages/ficfetch) (internal monorepo package) for AO3, FanFiction.net, and SIYE
- **State Management & Lifecycle:** `flutter_hooks`
- **Database (Local):** `drift` (Type-safe SQLite)
- **Backend Sync & Auth:** `supabase_flutter`, `local_auth`
- **Routing:** `auto_route`
- **Dependency Injection:** `get_it`, `injectable`
- **Networking:** `http`
- **UI & Animations:** `awesome_extensions`, `flutter_animate`, `google_fonts`

---

## 🚀 Getting Started

Follow these steps to build and run FicShelf locally.

### Prerequisites

- [Flutter SDK](https://docs.flutter.dev/get-started/install) (`^3.10.3`)
- A [Supabase](https://supabase.com/) project (for sync functionality)

### Installation

1. **Clone the repository**
   ```bash
   git clone https://github.com/yourusername/ficshelf.git
   cd ficshelf
   ```

2. **Install dependencies and configure git hooks**
   ```bash
   flutter pub get
   ./tool/setup_hooks.sh
   ```

3. **Generate required files**
   FicShelf uses code generation for routing, dependency injection, and the local database.
   ```bash
   dart run build_runner build --delete-conflicting-outputs
   ```

4. **Environment Setup**
   Create a `.env` file in the root directory and add your Supabase credentials:
   ```env
   SUPABASE_URL=your_supabase_project_url
   SUPABASE_ANON_KEY=your_supabase_anon_key
   ```
   *(Ensure `.env` is listed in your `.gitignore` to prevent leaking secrets).*

5. **Run the app**
   ```bash
   flutter run --dart-define-from-file=.env
   ```
   Pass the same flag to `flutter build`. Without it the app fails at startup with `Missing required environment value: SUPABASE_URL`.

### Running Tests

FicShelf is managed as a unified Dart Pub Workspace. Tests can be run directly from the repository root:

```bash
# Run FicShelf Flutter app tests
flutter test

# Run FicFetch scraping engine tests
dart test packages/ficfetch/test
```

---

## ☁️ Deploying Web To Cloudflare Pages

FicShelf's web build is a static Flutter bundle, so the cleanest Cloudflare setup is a **Direct Upload** deployment of `build/web`.

### Prerequisites

- [Wrangler](https://developers.cloudflare.com/pages/get-started/direct-upload/)
- A Cloudflare Pages project
- Cloudflare credentials available through `wrangler login` or:
  ```bash
  export CLOUDFLARE_ACCOUNT_ID=your_account_id
  export CLOUDFLARE_API_TOKEN=your_pages_api_token
  ```

### Build and deploy

1. Build the web app:
   ```bash
   flutter build web --release
   ```

2. Deploy the generated bundle:
   ```bash
   npx wrangler pages deploy build/web --project-name your-pages-project
   ```

3. Or use the included helper script to build and deploy in one step:
   ```bash
   ./tool/deploy_cloudflare_pages.sh your-pages-project
   ```

To create a preview deployment for a branch alias instead of production:

```bash
./tool/deploy_cloudflare_pages.sh your-pages-project preview-branch
```

The repo also includes [`web/_redirects`](web/_redirects) so Cloudflare Pages rewrites unknown paths back to `index.html`, which keeps Flutter routes like `/library/123` working after refreshes and direct visits.

### Web environment note

The values in `.env` are compiled into the app binary with `--dart-define-from-file=.env`. They are readable by anyone who has the build, and on web they are client-visible. Only put public browser-safe values there, such as your Supabase URL and anon key. Never place server secrets in the web build.

---

## 📁 Project Structure

FicShelf is a monorepo containing the Flutter client application and the `ficfetch` scraping engine:

```text
ficshelf/
├── lib/               # FicShelf Flutter client application
│   ├── core/          # Database (Drift), network, theme, and shared widgets
│   ├── features/      # UI features (library, details, download, edit, auth, settings)
│   └── services/      # Application services (metadata, auto-sync, backup)
├── packages/
│   └── ficfetch/      # Fanfiction metadata extraction library & proxy server (AO3, FFN, SIYE)
│       ├── lib/       # Scraping clients and parsing models
│       ├── test/      # Scraper test suite & offline fixtures
│       └── bin/       # CLI scraper & standalone proxy server (server.dart)
└── test/              # FicShelf integration and widget tests
```

---

## 🤝 Contributing

Contributions, issues, and feature requests are welcome!  
Feel free to check out the [issues page](https://github.com/yourusername/ficshelf/issues).

## 📄 License

This project is licensed under the MIT License.
