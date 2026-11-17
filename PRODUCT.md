# Product

<!-- impeccable:product-schema 1 -->

## Platform

adaptive

## Users
Fanfiction readers, collectors, and archivers who consume fics across multiple platforms (Archive of Our Own, FanFiction.net, etc.) and require a dependable, distraction-free personal library tracker.

## Product Purpose
FicShelf is an offline-first fanfiction tracker and personal archive organizer. It provides complete local management of reading progress, tags, custom shelves, and downloaded EPUBs via Drift/SQLite, coupled with seamless Supabase synchronization when connected.

## Positioning
Unlike general-purpose book trackers or fragmented browser bookmarks, FicShelf natively models fanfiction domains (fandoms, relationships, AO3 restricted works, word counts, chapter progress) and enforces full local data ownership.

## Operating Context
Used across mobile and desktop environments during active reading sessions, offline transit, and library management rituals. Often paired with e-readers, e-reader sync (BookFusion), and fanfiction archives.

## Capabilities and Constraints
- Local-first persistence: Drift/SQLite is the authoritative ground truth for UI.
- Supabase cloud synchronization with LWW reconciliation and conflict resolution.
- Device security: Biometric gating (fingerprint / Face ID) on startup.
- Connected services: BookFusion API key integration for direct uploads; AO3 session token for restricted/archive-locked fic access.
- Ongoing-fic refresh: opt-in checks of ongoing fics for new chapters or completion, paced per site, run on app open and resume, and in a daily background sweep that waits for charging and idle (Android; iOS schedules a charging-only processing task and the OS decides when it runs), with one summary notification when a background sweep finds updates.
- Milestones: account-synced achievements (library, reading, habit, seasonal) surfaced as dashboard banners and a Milestones screen; an earned unlock stays earned when stats later drop, and is only erased by Delete All Data (logout clears the local copy, which re-syncs on next login).
- Resilient offline mode: Explicit warnings before destructive actions or offline logouts.

## Brand Commitments
- Name: FicShelf
- Material 3 Expressive design language with a deep navy seed palette (`#00306B`).
- Reader-first focus: clean typography, tactile motion, no algorithmic clutter.

## Product Principles
1. **Local-first reliability**: Reading libraries are locally accessible at all times; network state never blocks access to your data.
2. **Reader privacy**: Credentials, reading history, and session tokens are securely handled and kept under the reader's control.
3. **Expressive Material craft**: Employ official Material 3 Expressive guidelines, high-touch spring physics, and clear spatial hierarchy.
4. **Transparent operational health**: Sync states, connectivity, and external integrations communicate their active status at a glance.
