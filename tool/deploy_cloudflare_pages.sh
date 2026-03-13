#!/usr/bin/env bash
set -euo pipefail

project_name="${1:-${CLOUDFLARE_PAGES_PROJECT:-}}"
branch_name="${2:-${CLOUDFLARE_PAGES_BRANCH:-}}"

if [[ -z "${project_name}" ]]; then
  cat <<'EOF' >&2
Usage: tool/deploy_cloudflare_pages.sh <project-name> [branch-name]

You can also set:
  CLOUDFLARE_PAGES_PROJECT
  CLOUDFLARE_PAGES_BRANCH
  CLOUDFLARE_ACCOUNT_ID
  CLOUDFLARE_API_TOKEN
EOF
  exit 1
fi

if ! command -v flutter >/dev/null 2>&1; then
  echo "flutter is required to build the web bundle." >&2
  exit 1
fi

if ! command -v npx >/dev/null 2>&1; then
  echo "npx is required to run Wrangler." >&2
  exit 1
fi

flutter build web --release

deploy_args=(pages deploy build/web --project-name "${project_name}")

if [[ -n "${branch_name}" ]]; then
  deploy_args+=(--branch "${branch_name}")
fi

npx --yes wrangler "${deploy_args[@]}"
