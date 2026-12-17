#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$REPO_ROOT"

errors=0

echo "[check] Validating shell script syntax (bash -n)..."
while IFS= read -r -d '' sh_file; do
    if ! bash -n "$sh_file"; then
        echo "[check] ERROR: Invalid bash syntax in $sh_file" >&2
        errors=$((errors + 1))
    fi
done < <(find "$REPO_ROOT" \( -name "*.sh" -o -path "$REPO_ROOT/bin/*" \) -not -path "*/.git/*" -type f -print0)

echo "[check] Validating JSON files in config/ and templates/..."
while IFS= read -r -d '' json_file; do
    if ! python3 -c 'import json, sys
with open(sys.argv[1], encoding="utf-8") as f:
    json.load(f)' "$json_file" 2>/dev/null; then
        echo "[check] ERROR: Invalid JSON in $json_file" >&2
        errors=$((errors + 1))
    fi
done < <(find "$REPO_ROOT/config" "$REPO_ROOT/templates" -name "*.json" -print0)

echo "[check] Validating SKILL.md frontmatter in skills/*/SKILL.md..."
if ! python3 - "$REPO_ROOT"/skills/*/SKILL.md <<'PY'
import sys

errors = 0
for path in sys.argv[1:]:
    with open(path, encoding="utf-8") as f:
        lines = f.read().splitlines()

    if not lines or lines[0].strip() != "---":
        print(f"[check] ERROR: {path}: missing opening '---' frontmatter delimiter", file=sys.stderr)
        errors += 1
        continue

    end_idx = None
    for i in range(1, len(lines)):
        if lines[i].strip() == "---":
            end_idx = i
            break

    if end_idx is None:
        print(f"[check] ERROR: {path}: missing closing '---' frontmatter delimiter", file=sys.stderr)
        errors += 1
        continue

    fm_lines = lines[1:end_idx]
    has_name = any(line.startswith("name:") and line.split(":", 1)[1].strip() for line in fm_lines)
    has_desc = any(line.startswith("description:") for line in fm_lines)
    if not has_name or not has_desc:
        print(f"[check] ERROR: {path}: frontmatter must define 'name' and 'description'", file=sys.stderr)
        errors += 1

sys.exit(1 if errors else 0)
PY
then
    errors=$((errors + 1))
fi

if [ -d "$REPO_ROOT/tests" ]; then
    echo "[check] Running test scripts in tests/..."
    while IFS= read -r -d '' test_file; do
        if ! "$test_file"; then
            echo "[check] ERROR: Test failed: $test_file" >&2
            errors=$((errors + 1))
        fi
    done < <(find "$REPO_ROOT/tests" -name "test_*.sh" -type f -print0)
fi

if [ "$errors" -ne 0 ]; then
    echo "[check] FAILED with $errors error(s)." >&2
    exit 1
fi

echo "[check] All checks passed."
