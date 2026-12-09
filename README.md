<div align="center">
  <img src="android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png" width="96" alt="FicShelf icon" />
  <h1>FicShelf</h1>
  <p><strong>A fanfiction library that lives on your device.</strong></p>
  <p>
    <a href="https://github.com/ficshelf-app/ficshelf/releases/latest"><img src="https://img.shields.io/github/v/release/ficshelf-app/ficshelf?label=release" alt="Latest release" /></a>
  </p>
  <p>
    <a href="https://github.com/ficshelf-app/ficshelf/releases/latest">Download</a> •
    <a href="#features">Features</a> •
    <a href="#supported-archives">Archives</a> •
    <a href="#android-app-vs-web-app">Android vs. Web</a> •
    <a href="docs/DEVELOPMENT.md">Developer Guide</a> •
    <a href="mailto:contact@ficshelf.app">Contact</a>
  </p>
</div>

<br />

<table>
  <tr>
    <td align="center" valign="top" width="20%">
      <img src="docs/screenshots/01-dashboard.png" width="100%" alt="Dashboard" /><br />
      <sub><strong>Dashboard</strong><br />Reading progress, stats &amp; discovery</sub>
    </td>
    <td align="center" valign="top" width="20%">
      <img src="docs/screenshots/02-library.png" width="100%" alt="Library" /><br />
      <sub><strong>Library</strong><br />Search &amp; shelves</sub>
    </td>
    <td align="center" valign="top" width="20%">
      <img src="docs/screenshots/03-details.png" width="100%" alt="Fic Details" /><br />
      <sub><strong>Fic Details</strong><br />Synopsis, pairings, tags &amp; EPUBs</sub>
    </td>
    <td align="center" valign="top" width="20%">
      <img src="docs/screenshots/05-library-scrolled.png" width="100%" alt="Generated Covers" /><br />
      <sub><strong>Cover Art</strong><br />Generated covers</sub>
    </td>
    <td align="center" valign="top" width="20%">
      <img src="docs/screenshots/04-settings.png" width="100%" alt="Settings" /><br />
      <sub><strong>Settings</strong><br />Integrations &amp; offline mode</sub>
    </td>
  </tr>
</table>

<br />

FicShelf tracks what you're reading, organizes fics into shelves, checks ongoing works for new chapters, and exports EPUBs. Your library lives on your device, so it works offline.

> [!NOTE]
> FicShelf is a personal hobby project built and maintained in spare time. No support, SLAs, or uptime are guaranteed, and hosted services (such as cloud sync or the web proxy) may change or go offline without notice. Guest / Offline mode and JSON export in Settings keep your data fully under your control.

## Getting started

1. **Install.** On Android, download the latest `.apk` from [GitHub Releases](https://github.com/ficshelf-app/ficshelf/releases/latest). On desktop or iOS, use the web app (see [Android app vs. web app](#android-app-vs-web-app)).
2. **Pick a mode.** Choose Guest / Offline mode, or create an account to sync across devices.
3. **Add your first fic.** Tap Add and paste an AO3, FanFiction.net, SIYE, or Wattpad link, or share a page from your mobile browser. FicShelf fills in the details automatically.
4. **Connect accounts (optional).** In Settings → Integrations, add your BookFusion API key, AO3 account, or FanFiction.net account. See [Accounts and integrations](#accounts-and-integrations).

## Features

| Area | What you get |
| --- | --- |
| Import | Paste a story URL, or share one from your mobile browser on Android/iOS, to pull title, author, synopsis, word count, chapter count, pairings, tags, and dates. Manual entry and editing work for any story. |
| Shelves | Group fics into custom shelves with their own colors and icons. Search, filter by status (`Unread`, `Reading`, `Finished`), shelf, or tags, and sort your collection. Every fic gets a cover generated locally from its title and author. |
| Progress | Step chapters from the Currently reading cards on your Dashboard. View words read, fics read, and authors read across time periods, and unlock milestones for reading habits, library growth, and seasonal reading. |
| Chapter checks | Check ongoing fics for new chapters on demand, or turn on automatic checks to spot new chapters and completed works. |
| EPUB and BookFusion | Save EPUB 3 files with the generated cover, or upload them (and update metadata) directly to your e-reader library through BookFusion. |
| Sync and backup | Browsing, searching, and updating progress work offline. Sign in to sync fics, shelves, and milestones across devices. Recover removed fics from Trash, or back up and restore your library as JSON anytime. |
| Privacy | An optional biometric lock (fingerprint / Face ID on native mobile) protects your library on startup. |

## Supported archives

| Site | Capabilities | Notes |
| --- | --- | --- |
| Archive of Our Own (AO3) | Metadata, EPUB generation, restricted works | Sign in via Settings for locked works |
| FanFiction.net (FFN) | Metadata, EPUB generation | Anonymous web scraping is capped at 15 chapters unless served via FicHub or an FFN email/password login |
| Sink Into Your Eyes (SIYE) | Metadata, EPUB generation | Full story and author metadata extraction |
| Wattpad | Metadata, EPUB generation | Accepts story or chapter links. Locked Paid Stories chapters are replaced with a short notice |
| [FicHub](https://fichub.net) (optional fallback) | Metadata and EPUB downloads | Toggle it in Settings; it can race all sources at once or act as a fallback only |

## Accounts and integrations

Everything here is optional and lives under Settings → Integrations.

- **AO3:** connect your account to read archive-locked / restricted works. Sessions renew automatically.
- **FanFiction.net:** sign in with your FFN email and password to download stories over 15 chapters through FFN's app API.
- **BookFusion:** add your API key to upload EPUBs and update metadata in your e-reader library.

## Android app vs. web app

FicShelf runs as a native mobile app (signed Android APKs on GitHub Releases, iOS and desktop builds from source) and as an installable Progressive Web App (PWA). Both share the same UI, local SQLite database, cloud sync, EPUB generator, and integrations.

> [!TIP]
> On Android, use the native APK for Share-to-Add, background update notifications, biometric lock, and direct archive connections. Use the PWA on desktop or iOS. FicShelf is designed for a mobile-sized viewport, so on wide desktop screens a narrower browser window gives the best layout.

<details>
<summary>Full comparison</summary>

<br />

| Capability | Native app (Android / iOS) | Web / PWA |
| --- | --- | --- |
| Installation | Install the APK from [GitHub Releases](https://github.com/ficshelf-app/ficshelf/releases/latest) (or build from source) | Open in a modern browser and optionally *Add to Home Screen* |
| How archives are fetched | Connects directly to AO3, FFN (`v3.geolb.com` app API), SIYE, and Wattpad from your device, racing the proxy/FicHub if enabled | Browsers block cross-origin requests and raw TCP sockets, so archive fetches and AO3/FFN logins are relayed through the FicShelf proxy (`api.ficshelf.app`) |
| Share-to-Add from browser | Supported: share any fic link directly into FicShelf | Not supported; copy and paste links manually |
| Background chapter checks | Scheduled automatically in the background (waits for charging and idle on Android, with optional Wi-Fi-only; OS-scheduled charging task on iOS) with a summary notification | Runs only while the app is open (pull to refresh or tap *Check for updates now* in Settings) |
| Biometric lock | Supported (fingerprint / Face ID on app open) | Not available |
| Credential storage | Your device's secure keystore / keychain | Browser storage (`localStorage` / `SharedPreferences`) |
| Local database | Native SQLite file in app storage | SQLite compiled to WebAssembly (`sqlite3.wasm`), cleared if you wipe browser site data |
| App updates | Android checks GitHub Releases every 24h and shows an in-app update banner | Updates automatically when you reload the web app |

</details>

## About this project

I'm a professional software developer with nearly ten years of experience, and I built FicShelf partly to learn what it's like to develop with an AI coding agent. The software industry is moving strongly in this direction, and I need to keep up with the tools of the trade.

I wrote a large share of the code with AI assistance. AI was only a development aid, and nothing is trained on fics or user data. I review the code closely and use the app nearly every day to make sure it works.

If you'd rather avoid software built this way, I respect that.

## Development and contributing

To build from source, self-host the web app or CORS proxy, run tests, or contribute, see the [Developer Guide](docs/DEVELOPMENT.md). The scraper engine and CLI are documented in [`packages/ficfetch/README.md`](packages/ficfetch/README.md).

Questions or feedback: [contact@ficshelf.app](mailto:contact@ficshelf.app)
