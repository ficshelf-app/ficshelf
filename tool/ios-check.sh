#!/usr/bin/env bash
# Sync, build, boot, install, launch, screenshot (iOS Simulator in the macvm VM).
# Usage: tool/ios-check.sh [DEVICE_NAME]   (default "iPhone 17 Pro")
# Output: /tmp/ios-shot.png on the host.
set -euo pipefail

BUNDLE_ID=app.ficshelf
DEVICE=${1:-iPhone 17 Pro}
HOST=macvm
BUILD_TIMEOUT=${BUILD_TIMEOUT:-3600}

cd "$(git rev-parse --show-toplevel)"

remote() { ssh "$HOST" "zsh -lc '$*'"; }

ssh -o ConnectTimeout=10 "$HOST" true \
  || { echo "VM unreachable: start it (see docs/ios-vm.md section 2)" >&2; exit 1; }

echo "== sync"
rsync -az --delete \
  --exclude build/ --exclude .dart_tool/ --exclude .git/ \
  --exclude ios/Pods --exclude android/ --exclude .idea/ \
  ./ "$HOST":~/app/

echo "== build (timeout ${BUILD_TIMEOUT}s)"
timeout "$BUILD_TIMEOUT" ssh "$HOST" \
  "zsh -lc 'cd ~/app && flutter build ios --simulator --dart-define-from-file=.env'"

echo "== boot $DEVICE"
remote "xcrun simctl boot \"$DEVICE\" 2>/dev/null || true; xcrun simctl bootstatus \"$DEVICE\" -b"

echo "== install and launch"
remote "cd ~/app && xcrun simctl install booted build/ios/iphonesimulator/Runner.app"
remote "xcrun simctl launch booted $BUNDLE_ID"

sleep 5
echo "== screenshot"
remote "xcrun simctl io booted screenshot /tmp/ios-shot.png"
scp -q "$HOST":/tmp/ios-shot.png /tmp/ios-shot.png
echo "wrote /tmp/ios-shot.png"
