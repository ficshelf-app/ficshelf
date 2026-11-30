<div align="center">
  <img src="android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png" width="96" alt="FicShelf icon" />
  <h1>FicShelf</h1>
  <p><strong>An offline-first fanfiction library tracker and personal archive organizer.</strong></p>
  <p>
    <a href="https://github.com/ficshelf-app/ficshelf/releases/latest">Download Android APK</a> •
    <a href="#pwa-web-vs-native-app">PWA vs. Native App</a> •
    <a href="docs/DEVELOPMENT.md">Developer Guide</a> •
    <a href="mailto:contact@ficshelf.app">Contact</a>
  </p>
</div>

---

FicShelf tracks what you're reading, organizes fics into shelves, checks ongoing works for new chapters, and exports EPUBs. It works offline.

> [!NOTE]
> **Personal Project Disclaimer**: FicShelf is a personal hobby project built and maintained in spare time. No support, SLAs, or uptime are guaranteed, and hosted services (such as cloud sync or the web proxy) may change or go offline without notice. You can always use **Guest / Offline mode** or export your library to JSON in Settings to keep full local control of your data.

## Screenshots

<table>
  <tr>
    <td align="center">
      <img src="docs/screenshots/01-dashboard.png" width="180" alt="Dashboard" /><br />
      <sub><strong>Dashboard</strong><br />Reading progress, stats &amp; discovery</sub>
    </td>
    <td align="center">
      <img src="docs/screenshots/02-library.png" width="180" alt="Library" /><br />
      <sub><strong>Library</strong><br />Search &amp; shelves</sub>
    </td>
    <td align="center">
      <img src="docs/screenshots/03-details.png" width="180" alt="Fic Details" /><br />
      <sub><strong>Fic Details</strong><br />Synopsis, pairings, tags &amp; EPUBs</sub>
    </td>
    <td align="center">
      <img src="docs/screenshots/05-library-scrolled.png" width="180" alt="Generated Covers" /><br />
      <sub><strong>Cover Art</strong><br />Generated covers</sub>
    </td>
    <td align="center">
      <img src="docs/screenshots/04-settings.png" width="180" alt="Settings" /><br />
      <sub><strong>Settings</strong><br />Integrations &amp; offline mode</sub>
    </td>
  </tr>
</table>

---

## Features

- **Quick Link Import**: Paste a story URL—or share straight from your mobile browser on Android/iOS—to pull title, author, synopsis, word count, chapter count, pairings, tags, and dates.
  - Supports **Archive of Our Own (AO3)**, **FanFiction.net (FFN)**, and **Sink Into Your Eyes (SIYE)**, with optional **[FicHub](https://fichub.net)** fallback.
  - Also supports manual entry and editing for any story.
- **Organize Your Shelf**:
  - Group fics into **custom shelves** with custom colors and icons.
  - Search, filter by status (`Unread`, `Reading`, `Finished`), shelf, or tags, and sort your collection.
  - Every fic gets a generated cover based on its title and author, rendered locally.
- **Track Progress, Stats & Milestones**:
  - Step chapters directly from the **Currently reading** cards on your Dashboard.
  - View reading stats (words read, fics read, authors read) across time periods.
  - Unlock **Milestones** for reading habits, library growth, and seasonal reading.
- **Offline-First with Optional Cloud Sync**:
  - The library lives on your device, so browsing, searching, and updating progress work offline.
  - Use **Offline / Guest mode** with zero account setup, or sign in to **sync your fics, shelves, and milestones** across devices.
  - Recover accidentally removed fics from **Trash**, or back up and restore your library as JSON anytime.
- **EPUB Downloads & BookFusion**:
  - Save **EPUB 3** files with the generated cover.
  - Connect your **BookFusion** API key to upload EPUBs (and update metadata) directly to your e-reader library.
- **Archive Accounts & Chapter Checks**:
  - **AO3**: Connect your account to access archive-locked / restricted works with automatic session renewal.
  - **FanFiction.net**: Sign in with your FFN email & password to download stories over 15 chapters directly via FFN's app API.
  - **Ongoing Fic Updates**: Check for new chapters on demand or turn on automatic checks to spot newly posted chapters and completed works.
- **Privacy & Security**:
  - Optional **Biometric Lock** (fingerprint / Face ID on native mobile) to protect your library on startup.

---

## Supported Archives

| Site | Capabilities | Notes |
| --- | --- | --- |
| **Archive of Our Own (AO3)** | Metadata, EPUB generation, restricted works | Sign in via Settings for locked works |
| **FanFiction.net (FFN)** | Metadata, EPUB generation | Anonymous web scraping is capped at 15 chapters unless served via FicHub or an FFN email/password login |
| **Sink Into Your Eyes (SIYE)** | Metadata, EPUB generation | Full story & author metadata extraction |
| **FicHub** *(optional fallback)* | Metadata & EPUB downloads | Toggleable in Settings; can race all sources at once or act as fallback only |

---

## PWA (Web) vs. Native App

FicShelf runs both as an installable **Progressive Web App (PWA)** in your browser and as a **native mobile app** (with signed Android APKs published on GitHub Releases, and iOS/desktop builds available from source).

Both versions share the same UI, local SQLite database, cloud sync, EPUB generator, and integrations—but browser restrictions cause some differences:

| Capability | Native App (Android / iOS) | Web / PWA |
| --- | --- | --- |
| **Installation** | Install APK from [GitHub Releases](https://github.com/ficshelf-app/ficshelf/releases/latest) (or build from source) | Open in a modern browser &amp; optionally *Add to Home Screen* |
| **How archives are fetched** | Connects directly to AO3, FFN (`v3.geolb.com` app API), and SIYE from your device, racing the proxy/FicHub if enabled | Browsers block cross-origin requests and raw TCP sockets, so archive fetches and AO3/FFN logins are relayed through the FicShelf proxy (`api.ficshelf.app`) |
| **Share-to-Add from browser** | Supported—share any fic link directly into FicShelf | Not supported; copy and paste links manually |
| **Background chapter checks** | Scheduled automatically in the background (waiting for charging &amp; idle on Android, with optional Wi-Fi-only; OS-scheduled charging task on iOS) with a summary notification | Runs only while the app is open (pull to refresh or tap *Check for updates now* in Settings) |
| **Biometric lock** | Supported (fingerprint / Face ID on app open) | Not available |
| **Credential storage** | Stored in your device's secure keystore / keychain | Stored in browser storage (`localStorage` / `SharedPreferences`) |
| **Local database** | Native SQLite file in app storage | SQLite compiled to WebAssembly (`sqlite3.wasm`), cleared if you wipe browser site data |
| **App updates** | Android checks GitHub Releases every 24h and surfaces an in-app update banner | Updates automatically when you reload the web app |

> [!TIP]
> On Android, use the **native APK** for Share-to-Add, background update notifications, biometric lock, and direct archive connections. Use the **PWA** on desktop or iOS.

*(Note: FicShelf is designed for a mobile-sized viewport—on wide desktop screens, narrowing your browser window gives the best layout.)*

---

## Getting Started (Users)

1. **Android**: Download the latest `.apk` from [GitHub Releases](https://github.com/ficshelf-app/ficshelf/releases/latest), install it, and choose either **Guest / Offline mode** or create an account to sync across devices.
2. **Add your first fic**: Tap the **Add** button, paste an AO3, FanFiction.net, or SIYE link (or share a page from your browser on mobile), and FicShelf fills in the details automatically.
3. **Optional integrations**: Open **Settings → Integrations** to connect your **BookFusion** API key, **AO3** account (for restricted works), or **FanFiction.net** account (for 15+ chapter stories).

---

## Development & Contributing

To build from source, self-host the web app or CORS proxy, run tests, or contribute, see the **[Developer Guide](docs/DEVELOPMENT.md)**.

- **Scraper Engine & CLI**: [`packages/ficfetch/README.md`](packages/ficfetch/README.md)
- **Contact**: [contact@ficshelf.app](mailto:contact@ficshelf.app)
