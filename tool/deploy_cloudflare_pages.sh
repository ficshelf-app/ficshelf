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

build_args=(web --release --wasm)

if [[ -f .env ]]; then
  build_args+=(--dart-define-from-file=.env)
elif [[ -z "${SUPABASE_URL:-}" || -z "${SUPABASE_ANON_KEY:-}" ]]; then
  cat <<'EOF' >&2
Missing .env and Supabase environment variables.

Create .env or set:
  SUPABASE_URL
  SUPABASE_ANON_KEY
  FICFETCH_PROXY_URL (optional)
EOF
  exit 1
fi

if [[ -n "${SUPABASE_URL:-}" ]]; then
  build_args+=(--dart-define "SUPABASE_URL=${SUPABASE_URL}")
fi

if [[ -n "${SUPABASE_ANON_KEY:-}" ]]; then
  build_args+=(--dart-define "SUPABASE_ANON_KEY=${SUPABASE_ANON_KEY}")
fi

if [[ -n "${FICFETCH_PROXY_URL:-}" ]]; then
  build_args+=(--dart-define "FICFETCH_PROXY_URL=${FICFETCH_PROXY_URL}")
fi

if [[ -n "${APP_VERSION:-}" ]]; then
  build_args+=(--dart-define "APP_VERSION=${APP_VERSION}")
fi

flutter build "${build_args[@]}"

deploy_args=(pages deploy build/web --project-name "${project_name}")

if [[ -n "${branch_name}" ]]; then
  deploy_args+=(--branch "${branch_name}")
fi

npx --yes wrangler "${deploy_args[@]}"
