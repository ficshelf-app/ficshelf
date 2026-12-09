# iOS build and simulator VM

## 1. Purpose and rule

Primary development is on this Linux host. iOS builds and the iOS Simulator need macOS, so a macOS 26 (Tahoe) x86-64 VM named `mac` provides them. It is run by `reims-ctl` (QEMU with a virtual GPU) and reached over SSH as `macvm`.

**Rule: develop on the host, build and simulate in the VM over SSH. Never edit code in the VM.** `~/app` in the guest is a disposable copy; the host repo is the source of truth.

**Verified:** the iOS 26.5 Simulator boots and renders on this x86-64 macOS 26.7 guest (about 1 minute from `simctl boot` to a settled home screen; icons load in over the first minute). **Verified:** ficshelf builds (`flutter build ios --simulator`), installs and launches in the simulator, and Marionette drives it over an SSH tunnel (section 5). If the simulator fails or the VM's display shows corruption, tell the user and stop. Do not work around it.

**Heads up:** Flutter warns that "a future version of Flutter will require an Apple Silicon Mac to build applications". This Intel guest works today; it may stop working with a later Flutter.

## 2. Preflight

Run these before any iOS work:

```sh
distrobox enter reims -- ~/.cargo/bin/reims-ctl list      # is `mac` running?
ssh macvm true && echo up                    # is SSH reachable?
```

If the VM is not running, start it (the host is immutable, so reims-ctl lives in the `reims` distrobox; use its full path, since `~/.cargo/bin` is not on the container's PATH):

```sh
distrobox enter reims -- ~/.cargo/bin/reims-ctl start mac
```

Then poll `ssh -o ConnectTimeout=5 macvm true` until it succeeds (boot takes minutes; never block without a timeout). Other commands: `stop mac`, `show mac`, `logs mac`, `snapshot mac`. Disk state persists across stops.

If `ssh macvm true` fails with the VM running: see Pitfalls. If `xcrun simctl list devices available` fails or shows no iOS runtime, or a simulator will not boot, tell the user: "The iOS Simulator is unavailable in the VM (runtime missing or simulator will not boot). I need you to check it by hand in the VM window." Do not retry in a loop.

Guest facts: 8 CPUs, 15 GB RAM, user-mode networking, host `127.0.0.1:2222` forwards to guest port 22 (`reims-ctl set mac --ssh-port 2222`, applies at VM start). `~/.ssh/config` has `Host macvm` (127.0.0.1, port 2222, ControlMaster auto, ControlPersist 10m, ServerAliveInterval 30). Guest user: `carter`. Guest tools, all under the home directory (no sudo, no Homebrew): Xcode 26.5 in /Applications, Flutter 3.50.2 in `~/flutter` (same as the host), Ruby 3.4 via rbenv in `~/.rbenv` with CocoaPods 1.17, libyaml in `~/.local`. PATH is set in the guest's `~/.zprofile`, so always use `zsh -lc`. macOS has no `timeout` command: bound guest commands from the host, as `timeout 20 ssh macvm '...'`.

## 3. Sync

From the repo root:

```sh
rsync -az --delete \
  --exclude build/ --exclude .dart_tool/ --exclude .git/ \
  --exclude ios/Pods --exclude android/ --exclude .idea/ \
  ./ macvm:~/app/
```

- `--delete` removes files in `~/app` that are gone from the host, except excluded paths are neither sent nor deleted (excludes also protect the guest's `build/`, `.dart_tool/` and `ios/Pods` from `--delete`). Never run rsync the other way.
- `~/app` is the only copy the VM builds from. Sync before every build.
- `ios/Pods` is excluded so the guest keeps its own CocoaPods state. `Podfile.lock` is synced, so `pod install` runs in the guest only when it changes.

## 4. Build and run

Always wrap guest commands in a login shell so Flutter, Ruby and CocoaPods are on PATH:

```sh
ssh macvm 'zsh -lc "cd ~/app && flutter build ios --simulator"'
```

Builds are slow: run them in the background with a timeout and poll (see Pitfalls).

simctl (run via `ssh macvm 'zsh -lc "..."'`):

```sh
xcrun simctl list devices available                         # list
xcrun simctl boot "iPhone 17 Pro"                               # boot by name or UDID
xcrun simctl bootstatus "iPhone 17 Pro" -b                      # wait until booted
xcrun simctl install booted build/ios/iphonesimulator/Runner.app
xcrun simctl launch booted app.ficshelf                     # by bundle id
xcrun simctl terminate booted app.ficshelf
xcrun simctl uninstall booted app.ficshelf
```

### `tool/ios-check.sh [DEVICE_NAME]`

Syncs, builds (with `--dart-define-from-file=.env`, which rsync copies to the guest), boots the device, installs, launches `app.ficshelf`, and writes `/tmp/ios-shot.png` on the host. The first build took several minutes; run it in the background and log to a file. Judge success by the script's exit status or its last line (`wrote /tmp/ios-shot.png`), not by grepping the log for "error": Flutter's Swift Package Manager warning contains that word.

On the first build Flutter migrated the guest's copy of the iOS project ("Updating minimum iOS deployment target to 15.0", "Upgrading project.pbxproj / AppFrameworkInfo.plist / Podfile"). Those changes live only in `~/app` and are overwritten by the next rsync; the host's `ios/` is untouched.

## 5. Seeing and driving the app

Screenshot:

```sh
ssh macvm 'zsh -lc "xcrun simctl io booted screenshot /tmp/s.png"' && scp macvm:/tmp/s.png /tmp/s.png
```

Other simctl:

```sh
xcrun simctl openurl booted "myapp://path"
xcrun simctl push booted app.ficshelf payload.json     # payload.json is a file in the guest
xcrun simctl privacy booted grant camera app.ficshelf  # grant|revoke|reset
xcrun simctl spawn booted log stream --predicate 'process == "Runner"'   # unbounded: run it from the host as `timeout 20 ssh macvm 'zsh -lc "..."'`
```

### Flutter-level driving (Marionette MCP, DevTools, hot reload)

1. In the VM, run the app in the background, logging to a file:
   `ssh macvm 'zsh -lc "cd ~/app && (tail -f /dev/null | nohup flutter run -d <sim-udid> --dart-define-from-file=.env > /tmp/run.log 2>&1 &)"'`
   (get the UDID from `simctl list devices booted`; the `tail -f /dev/null` keeps stdin open so `flutter run` stays alive). Wait for the URI line in the log; the first debug run takes a while.
2. Read the VM service URI from the log: `ssh macvm 'grep -m1 "http://127.0.0.1" /tmp/run.log'`. It looks like `http://127.0.0.1:PORT/TOKEN=/`.
3. Tunnel it, backgrounded, and keep the pid:
   ```sh
   ssh -N -o ControlPath=none -L 8181:127.0.0.1:PORT macvm & echo $! > /tmp/tunnel.pid
   ```
4. Connect Marionette MCP or DevTools to `ws://127.0.0.1:8181/TOKEN=/ws`.
5. Hot reload and restart go through that connection, or through `flutter run`'s stdin (`r`, `R`) if you started it with a FIFO. After syncing changed files, reload.
6. Done: `kill $(cat /tmp/tunnel.pid)`, and quit `flutter run` in the guest by its pid.

The port and token change on every `flutter run`, so redo the tunnel and `connect` after each restart. ficshelf already initialises Marionette in debug builds (`lib/main.dart`); the build from `tool/ios-check.sh` is debug too, but only `flutter run` exposes a VM service you can reach, so use it for driving.

Verified over this tunnel: `connect`, `get_interactive_elements`, `tap` by text, `take_screenshots`. The screen is 402x874 logical points. Do not re-tap the already-selected Library tab; it focuses the search field. Hot reload and restart through Marionette after an rsync are not yet verified.

## 6. Pitfalls

- First build takes many minutes (Pods, Xcode). Never run builds in the foreground without a timeout: background them, log to a file, poll.
- One build at a time. The VM has 8 CPUs, and its share suffers if the host is busy; avoid heavy host work during builds.
- The VM disk fills (DerivedData, simulator runtimes, build/). Check `df -h /` in the guest; do not run `flutter clean` or `pod` resets unless needed, since they force a full rebuild.
- If ssh hangs: the stale ControlMaster socket or a dead VM. Run `ssh -O exit macvm` (or delete the socket under `~/.ssh/cm/`), then `ssh -o ConnectTimeout=5 macvm true`. If still dead, check `distrobox enter reims -- ~/.cargo/bin/reims-ctl list` and `logs mac`.
- First use of xcodebuild may need `sudo xcodebuild -license accept` once, in the guest.
- Simulator builds need no code signing; pass no signing flags.
- Port 2222 is only forwarded at VM start; after changing `--ssh-port`, restart the VM.
- Never edit files in `~/app` on the guest; the next `rsync --delete` erases them.

## 7. Setup state checklist (user ticks once)

Ticked items were verified by hand.

- [x] Xcode 26.5 installed and selected
- [x] iOS 26.5 Simulator runtime installed
- [x] Simulator boots and renders (iPhone 17 Pro)
- [x] Flutter and CocoaPods installed; `flutter doctor` is green for Xcode (Android and Chrome are not needed)
- [x] SSH key copied, `ssh macvm true` works without a prompt
- [x] ficshelf built and launched in the simulator with `tool/ios-check.sh`; Marionette drove it over the tunnel
- [ ] `reims-ctl snapshot mac` taken after the above
