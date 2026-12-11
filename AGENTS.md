# AGENTS.md

## 1. Collaboration

- **Milestone Checkpoints**: Pause at each user-testable milestone. Report what changed, show verification, outline next steps, and wait for confirmation.
- **Active Pushback**: When a request adds complexity or a questionable tradeoff, challenge it. Suggest configuration, an existing abstraction, or doing nothing.
- **Screenshot UI changes**: After any visible change, run the app (section 8), take a screenshot, view it, and put its absolute path in the report. State plainly when you could not run the app.

---

## 2. Planning

Before non-trivial work, invoke `/ponytail`, then produce a brief plan:

- **Size Estimate**: affected files and LOC.
- **Architecture & Refactors**: preparatory refactors needed for the feature to slot in.
- **Tradeoffs & Drawbacks**: risks and constraints.
- **Testing & Verification**: smoke tests, happy-path flows, manual steps, screenshots.
- **Testable Milestones**: where execution pauses for review.

---

## 3. Coding Standards

- **Modern Dart**: use pattern matching, records, sealed classes, and extension types.
- **Rule of Three**: tolerate slight duplication until the third occurrence.
- **Boy Scout**: refactor surrounding code when the feature needs it, in a separate commit before the behavioral change.
- **Self-documenting**: express intent through names and small functions; reserve comments for the rare non-obvious why.
- **Dependencies**: adopt well-maintained libraries that remove real boilerplate; write one-liners in-house.
- **Tests**: smoke and happy-path integration tests for critical flows. Give the user a concise manual verification checklist.

---

## 4. Tooling

- Run [`./tool/setup_hooks.sh`](tool/setup_hooks.sh) once per clone. The pre-commit hook formats staged files, runs `dart analyze`, and runs the design-token check.
- Hand off with zero analyzer errors or warnings.
- If `hot_reload` or `hot_restart` fails with RPC error `-32603`, run `dart analyze` first: it is a Dart compilation failure.

---

## 5. Git

- Conventional Commits, single-line, imperative: `<type>(<scope>): <subject>`, enforced by the `commit-msg` hook (`feat(ao3): add feature`).
- Atomic commits; refactors never share a commit with behavioral changes.

---

## 6. References

Read before modifying the matching subsystem:
- [DESIGN.md](DESIGN.md): read before any UI change: layout, status colour, motifs, copy tone
- [docs/DEVELOPMENT.md](docs/DEVELOPMENT.md): setup, `.env`, tests, builds, CI
- [docs/integrations/bookfusion.md](docs/integrations/bookfusion.md): BookFusion API and lifecycle
- AO3: [docs/integrations/ao3.md](docs/integrations/ao3.md) and [packages/ficfetch/docs/specs/ao3.md](packages/ficfetch/docs/specs/ao3.md)
- FFN: [docs/integrations/ffn.md](docs/integrations/ffn.md) and [packages/ficfetch/docs/specs/ffn_app_api.md](packages/ficfetch/docs/specs/ffn_app_api.md)
- Wattpad: [docs/integrations/wattpad.md](docs/integrations/wattpad.md) and [packages/ficfetch/docs/specs/wattpad.md](packages/ficfetch/docs/specs/wattpad.md)
- [packages/ficfetch/README.md](packages/ficfetch/README.md): scraper engine

---

## 7. Device Installs

Update physical devices in place with `adb -s <device> install -r <apk>`. `flutter install` and `adb uninstall` wipe local app data. If `adb` rejects the install over a signature or version mismatch, stop and ask the user.

---

## 8. Running the App

Every `flutter run` and `flutter build` needs `--dart-define-from-file=.env`, or startup throws `Missing required environment value: SUPABASE_URL`. `flutter test` does not.

Drive a running app with the `marionette-flutter-drive-app` skill: connect, `get_interactive_elements`, tap, `take_screenshots`, `hot_reload`. Never re-tap the selected Library tab: it focuses the search field.

- **Android emulator**: AVDs are `pixel9pro_api37` and `onn_tv_api34`.
  ```sh
  emulator -avd pixel9pro_api37 &
  flutter run -d emulator-5554 --dart-define-from-file=.env
  ```
- **Web**: `flutter run -d chrome --dart-define-from-file=.env`. Web hot restart is broken: use a profile build (`--profile`) and resize the viewport over CDP.
- **iOS**: needs the macOS VM. Follow [docs/ios-vm.md](docs/ios-vm.md); `tool/ios-check.sh` builds, launches, and screenshots to `/tmp/ios-shot.png`.
