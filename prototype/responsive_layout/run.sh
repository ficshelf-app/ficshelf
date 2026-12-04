#!/usr/bin/env bash
# PROTOTYPE: responsive list–detail layout. Open http://localhost:8090 and resize past 600/840/1200.
set -euo pipefail
cd "$(dirname "$0")/../.."
out="${PANE_SCRATCH_DIR:-${TMPDIR:-/tmp}}/ficshelf_responsive_web"
flutter build web --profile --dart-define-from-file=.env -o "$out"
cd "$out"
exec python3 -m http.server 8090 --bind 127.0.0.1
