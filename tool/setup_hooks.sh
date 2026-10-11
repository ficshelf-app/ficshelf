#!/usr/bin/env bash
set -e

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

chmod +x "$REPO_ROOT/tool/git_hooks/pre-commit"
chmod +x "$REPO_ROOT/tool/git_hooks/commit-msg"

git config core.hooksPath tool/git_hooks

if [ -d "$REPO_ROOT/.git/hooks" ]; then
  cp "$REPO_ROOT/tool/git_hooks/pre-commit" "$REPO_ROOT/.git/hooks/pre-commit"
  cp "$REPO_ROOT/tool/git_hooks/commit-msg" "$REPO_ROOT/.git/hooks/commit-msg"
  chmod +x "$REPO_ROOT/.git/hooks/pre-commit" "$REPO_ROOT/.git/hooks/commit-msg"
fi

echo "✅ Git hooks configured and installed."
