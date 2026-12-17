#!/usr/bin/env bash
# Ref: docs/adr/0001-arquitectura-declarativa-multi-dominio.md
# Ref: docs/adr/0004-frontera-motor-publico-mapa-ecosistema-local.md
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_DIR="${GEMINI_CONFIG_DIR:-$HOME/.gemini/config}"
LOCAL_BIN_DIR="${LOCAL_BIN_DIR:-$HOME/.local/bin}"
OPENCODE_CONFIG_DIR="${OPENCODE_CONFIG_DIR:-$HOME/.config/opencode}"

mkdir -p "$CONFIG_DIR" "$LOCAL_BIN_DIR" "$OPENCODE_CONFIG_DIR"

# 1. Clean legacy embedded Git repository in ~/.gemini/config (if present)
if [ -d "$CONFIG_DIR/.git" ] || [ -f "$CONFIG_DIR/.gitignore" ]; then
    rm -rf "$CONFIG_DIR/.git" "$CONFIG_DIR/.gitignore"
    echo "[bootstrap] Cleaned legacy .git / .gitignore from $CONFIG_DIR"
fi

# 2. Remove legacy ~/.gemini/config/skills directory (symlinks and duplicated copies)
#    so ~/.gemini/config/skills.json is the single declarative source of truth.
if [ -d "$CONFIG_DIR/skills" ] || [ -L "$CONFIG_DIR/skills" ]; then
    rm -rf "$CONFIG_DIR/skills"
    echo "[bootstrap] Cleaned legacy $CONFIG_DIR/skills directory (zero symlinks)"
fi

# 3. Install declarative global configuration files
#    Note: Antigravity's Language Server (fs.ParseAbsolutePath) does not expand
#    tilde (~/) in JSON config paths, so we resolve REPO_ROOT and $HOME into
#    absolute paths when provisioning ~/.gemini/config/skills.json.
install -m 0644 "$REPO_ROOT/config/GEMINI.md" "$CONFIG_DIR/GEMINI.md"

if [ ! -f "$CONFIG_DIR/ECOSYSTEM_MAP.md" ]; then
    install -m 0644 "$REPO_ROOT/templates/ECOSYSTEM_MAP.md" "$CONFIG_DIR/ECOSYSTEM_MAP.md"
    echo "[bootstrap] Initialized $CONFIG_DIR/ECOSYSTEM_MAP.md from template"
else
    echo "[bootstrap] Preserved existing $CONFIG_DIR/ECOSYSTEM_MAP.md"
fi

SKILLS_LOCAL_FILE="${SKILLS_LOCAL_FILE:-$REPO_ROOT/config/skills.local.json}"
python3 - "$REPO_ROOT" "$REPO_ROOT/config/skills.json" "$SKILLS_LOCAL_FILE" "$CONFIG_DIR/skills.json" <<'PY'
import json
import os
import sys

repo_root, base_file, local_file, out_file = sys.argv[1:5]
home_dir = os.path.expanduser("~")


def resolve_path(raw_path: str) -> str:
    if raw_path.startswith("~/"):
        expanded = os.path.join(home_dir, raw_path[2:])
    elif raw_path == "~":
        expanded = home_dir
    elif os.path.isabs(raw_path):
        expanded = raw_path
    else:
        expanded = os.path.join(repo_root, raw_path)
    return os.path.realpath(expanded)


def load_entries(path: str) -> list[dict]:
    with open(path, encoding="utf-8") as f:
        data = json.load(f)
    if not isinstance(data, dict) or not isinstance(data.get("entries"), list):
        raise ValueError(f"Invalid skills manifest schema in {path}: expected object with 'entries' list")
    return data["entries"]


resolved_entries = []
seen_paths = set()


def append_entries(path: str, default_optional: bool = False) -> None:
    for entry in load_entries(path):
        if not isinstance(entry, dict) or not isinstance(entry.get("path"), str) or not entry["path"]:
            raise ValueError(f"Invalid entry in {path}: {entry!r}")
        optional = entry.get("optional", default_optional)
        if not isinstance(optional, bool):
            raise ValueError(f"Invalid 'optional' flag in {path}: {entry!r}")
        resolved = resolve_path(entry["path"])
        if not os.path.isdir(resolved):
            if optional:
                print(f"[bootstrap] Skipping missing optional skill path: {resolved}", file=sys.stderr)
                continue
            raise FileNotFoundError(f"Required skill directory not found: {resolved} (from {path})")
        if resolved not in seen_paths:
            seen_paths.add(resolved)
            clean_entry = {k: v for k, v in entry.items() if k != "optional"}
            resolved_entries.append({**clean_entry, "path": resolved})


append_entries(base_file, default_optional=False)
if os.path.isfile(local_file):
    append_entries(local_file, default_optional=True)

with open(out_file, "w", encoding="utf-8") as f:
    json.dump({"entries": resolved_entries}, f, indent=2)
    f.write("\n")
PY
chmod 0644 "$CONFIG_DIR/skills.json"

# 4. Install OpenCode Flatpak CLI wrapper and declarative config (ADR-0003)
install -m 0755 "$REPO_ROOT/bin/opencode" "$LOCAL_BIN_DIR/opencode"
sed "s|\"~/|\"$HOME/|g" "$REPO_ROOT/config/opencode.json" > "$OPENCODE_CONFIG_DIR/opencode.json"
chmod 0644 "$OPENCODE_CONFIG_DIR/opencode.json"
install -m 0644 "$REPO_ROOT/config/opencode-models.json" "$OPENCODE_CONFIG_DIR/models.json"

echo "[bootstrap] Installed $CONFIG_DIR/GEMINI.md"
echo "[bootstrap] Installed $CONFIG_DIR/skills.json"
echo "[bootstrap] Installed $LOCAL_BIN_DIR/opencode"
echo "[bootstrap] Installed $OPENCODE_CONFIG_DIR/opencode.json"
echo "[bootstrap] Installed $OPENCODE_CONFIG_DIR/models.json"
echo "[bootstrap] Done."
