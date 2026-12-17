#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

FAKE_CLI_DIR="$TMP_DIR/cli/1.0.0"
FAKE_BIN_DIR="$TMP_DIR/bin"
FAKE_CFG_DIR="$TMP_DIR/gemini_cfg"
FAKE_OC_DIR="$TMP_DIR/opencode_cfg"
mkdir -p "$FAKE_CLI_DIR" "$FAKE_BIN_DIR" "$FAKE_CFG_DIR" "$FAKE_OC_DIR"

cat >"$FAKE_CLI_DIR/opencode-cli" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
if [ "${1:-}" = "models" ]; then
    printf '%s\n' "${MOCK_MODELS:-}"
    exit 0
fi
if [ "${1:-}" = "run" ]; then
    has_json=0
    for arg in "$@"; do
        if [ "$arg" = "--format" ] || [ "$arg" = "json" ]; then
            has_json=$((has_json + 1))
        fi
    done
    if [ "$has_json" -ge 2 ]; then
        printf '{"type":"args","argv":"%s"}\n' "$*"
    else
        printf 'ARGV:%s\n' "$*"
    fi
    exit 0
fi
printf 'OTHER:%s\n' "$*"
EOF
chmod +x "$FAKE_CLI_DIR/opencode-cli"

assert_eq() {
    local expected="$1"
    local actual="$2"
    local label="$3"
    if [ "$expected" != "$actual" ]; then
        echo "[test] FAIL ($label): expected '$expected', got '$actual'" >&2
        exit 1
    fi
}

# 1. Verify bootstrap.sh deploys models.json
GEMINI_CONFIG_DIR="$FAKE_CFG_DIR" \
LOCAL_BIN_DIR="$FAKE_BIN_DIR" \
OPENCODE_CONFIG_DIR="$FAKE_OC_DIR" \
    "$REPO_ROOT/bootstrap.sh" >/dev/null

if [ ! -f "$FAKE_OC_DIR/models.json" ]; then
    echo "[test] FAIL: bootstrap.sh did not install $FAKE_OC_DIR/models.json" >&2
    exit 1
fi

export OPENCODE_CLI_ROOT="$TMP_DIR/cli"
export OPENCODE_CONFIG_DIR="$FAKE_OC_DIR"
unset OPENCODE_MODELS_FILE || true

# 2. Free tier detection and agent resolution
export MOCK_MODELS=$'opencode/deepseek-v4.1-flash-free\nopencode/muse-ember-1.1-free'
assert_eq "free" "$("$FAKE_BIN_DIR/opencode" --active-tier)" "active-tier free"
assert_eq "ARGV:run --model opencode/deepseek-v4.1-flash-free --agent dev hello" \
    "$("$FAKE_BIN_DIR/opencode" run --agent dev hello)" "free dev resolution"
assert_eq "ARGV:run --model opencode/muse-ember-1.1-free --agent analyst inspect" \
    "$("$FAKE_BIN_DIR/opencode" run --agent analyst inspect)" "free analyst resolution"

# 3. Paid tier detection and agent resolution
export MOCK_MODELS=$'opencode-go/deepseek-v4.1-flash\nopencode/deepseek-v4.1-flash-free\nopencode/muse-ember-1.1-free'
assert_eq "paid" "$("$FAKE_BIN_DIR/opencode" --active-tier)" "active-tier paid"
assert_eq "ARGV:run --model opencode-go/deepseek-v4.1-flash --agent dev hello" \
    "$("$FAKE_BIN_DIR/opencode" run --agent dev hello)" "paid dev resolution"
assert_eq "ARGV:run --model opencode-go/deepseek-v4.1-flash --agent analyst inspect" \
    "$("$FAKE_BIN_DIR/opencode" run --agent analyst inspect)" "paid analyst resolution"

# 4. Explicit --model / -m respected
assert_eq "ARGV:run --agent dev --model custom/model hello" \
    "$("$FAKE_BIN_DIR/opencode" run --agent dev --model custom/model hello)" "explicit --model"
assert_eq "ARGV:run --agent=analyst -m=custom/other inspect" \
    "$("$FAKE_BIN_DIR/opencode" run --agent=analyst -m=custom/other inspect)" "explicit -m="

# 5. --format json stdout integrity
json_out="$("$FAKE_BIN_DIR/opencode" run --agent dev --format json hello)"
python3 -c 'import json, sys; data = json.loads(sys.argv[1]); assert "--model opencode-go/deepseek-v4.1-flash" in data["argv"]' "$json_out"

# 6. Fail-loud when models.json is missing
if OPENCODE_MODELS_FILE="$TMP_DIR/nonexistent.json" "$FAKE_BIN_DIR/opencode" --active-tier >/dev/null 2>"$TMP_DIR/err.log"; then
    echo "[test] FAIL: expected non-zero exit when models.json is missing" >&2
    exit 1
fi
grep -q "ERROR: Models mapping file not found" "$TMP_DIR/err.log"

echo "[test] All opencode wrapper tests passed."
