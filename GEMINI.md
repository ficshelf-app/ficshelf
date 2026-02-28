---
description: FicShelf Project Guidelines and Context
---

# GEMINI.md - FicShelf Project

> This file defines project-specific rules, architecture, and context for the **FicShelf** application. It serves as the primary system map and rulebook for agents operating in this workspace.

## 📱 Project Overview

**FicShelf** is a Flutter application designed to track and manage fanfictions. It supports adding fictions via URL sharing or manual entry, and uses a local database synced with Supabase.

- **Primary Agent:** `mobile-developer` (Standard for Flutter projects)
- **Key Skills:** `mobile-design`, `clean-code`, `database-design`

## 🛠️ Tech Stack & Core Libraries

- **Framework:** Flutter (target SDK: ^3.10.3)
- **State Management / Lifecycle:** `flutter_hooks`
- **Database / Local Storage:** `drift` (SQLite) & `shared_preferences`
- **Backend / Authentication:** `supabase_flutter`, `local_auth`
- **Routing:** `auto_route`
- **Dependency Injection:** `get_it` & `injectable`
- **Networking:** `dio` supplemented with `dio_smart_retry`
- **Styling / UI:** `system_theme`, `awesome_extensions`, `google_fonts`, `flutter_animate`

### Directory Structure

- `lib/components/`: Reusable UI widgets and layout components.
- `lib/database/`: Drift DAOs, tables, and database configuration.
- `lib/hooks/`: Custom Flutter hooks for simplified state management.
- `lib/models/`: Data models and entities.
- `lib/routes/`: AutoRoute screen definitions and page UI logic.
- `lib/services/`: External API services and Supabase integrations.
- `lib/utils/`: Helper functions, global utilities, and extension methods.

## ✍️ Coding Conventions (MANDATORY)

Based on established project patterns and recent refactoring efforts, all new code and AI-generated updates MUST adhere strictly to the following rules:

### 1. UI & Styling Extensions
- **Avoid Legacy Widgets:** Do NOT use verbose layout widgets like `Padding`, `Center`, `Expanded`, or `GestureDetector` if a concise extension method is available. Prefer using extension methods provided by `awesome_extensions` (or defined in `lib/utils/`).
- **Transparency / Alpha:** Always use `.alphaPercent(...)` for modifying color transparency. Specifically, DO NOT use `.withValues(alpha: ...)` or `.withAlpha(...)`.

### 2. State & Hooks over Builders
- **Use Hooks:** Extensively utilize `flutter_hooks`. 
- **Stream Handling:** Always replace `StreamBuilder` widgets with `useStream()` to maintain clean and concise widget trees.

### 3. Platform Checks
- **Minimize Platform Specifics:** Avoid explicit platform checks like `kIsWeb` in generic UI code. Ensure logic is platform-agnostic and relies on adaptive layout principles unless specifically handling native APIs (like iOS/Android share intents).

### 4. Testing
- Use `flutter_test` and `mockito` for unit testing.
- When dealing with Supabase, utilize `mock_supabase_http_client` for mocking backend network calls in tests.