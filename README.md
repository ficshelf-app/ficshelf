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
- **State Management & Lifecycle:** `flutter_hooks`
- **Database (Local):** `drift` (Type-safe SQLite)
- **Backend Sync & Auth:** `supabase_flutter`, `local_auth`
- **Routing:** `auto_route`
- **Dependency Injection:** `get_it`, `injectable`
- **Networking:** `dio` alongside `dio_smart_retry`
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

2. **Install dependencies**
   ```bash
   flutter pub get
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
   flutter run
   ```

---

## 📁 Project Structure

```text
lib/
├── components/   # Reusable UI widgets and layout components
├── database/     # Drift DAOs, tables, and database configuration
├── hooks/        # Custom Flutter hooks for simplified state management
├── models/       # Data models and entities
├── routes/       # AutoRoute screen definitions and page UI logic
├── services/     # External API services and Supabase integrations
└── utils/        # Helper functions, global utilities, & extension methods
```

---

## 🤝 Contributing

Contributions, issues, and feature requests are welcome!  
Feel free to check out the [issues page](https://github.com/yourusername/ficshelf/issues).

## 📄 License

This project is licensed under the MIT License.
