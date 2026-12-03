#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$REPO_ROOT"

echo "[check] Running repository verification..."

# Validate shell scripts if present
while IFS= read -r -d '' sh_file; do
    bash -n "$sh_file"
done < <(find "$REPO_ROOT" -name "*.sh" -not -path "*/.git/*" -print0)

# Add project-specific test and linter commands below:
# e.g. pytest, ruff check ., npm test, luajit tests/run.lua

echo "[check] All checks passed."
