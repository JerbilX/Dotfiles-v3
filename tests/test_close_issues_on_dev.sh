#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TEMPLATE="$REPO_ROOT/skills/issue-driven-workflow/resources/close-issues-on-dev.yml"
WORKFLOW="$REPO_ROOT/.github/workflows/close-issues-on-dev.yml"

diff -u "$TEMPLATE" "$WORKFLOW"

SCRIPT="$(python3 - "$WORKFLOW" <<'PY'
import sys

with open(sys.argv[1], encoding="utf-8") as f:
    lines = f.read().splitlines()

idx = next((i for i, l in enumerate(lines) if l.strip() == "script: |"), None)
if idx is None:
    raise SystemExit("ERROR: 'script: |' block not found in workflow")

block = []
for line in lines[idx + 1:]:
    if line.strip() and not line.startswith("            "):
        break
    block.append(line[12:] if line.startswith("            ") else "")

print("\n".join(block))
PY
)"

node - "$SCRIPT" <<'JS'
const assert = require('node:assert/strict');
const script = process.argv[2];

const AsyncFunction = Object.getPrototypeOf(async function () {}).constructor;
const runScript = new AsyncFunction('github', 'context', 'core', script);

function makeHarness(body, handlers) {
  const calls = { get: [], update: [], info: [], warning: [], setFailed: [] };
  const core = {
    info: (msg) => calls.info.push(msg),
    warning: (msg) => calls.warning.push(msg),
    setFailed: (msg) => calls.setFailed.push(msg),
  };
  const github = {
    rest: {
      issues: {
        get: async ({ issue_number }) => {
          calls.get.push(issue_number);
          const handler = handlers[issue_number];
          if (!handler) throw Object.assign(new Error('Not Found'), { status: 404 });
          if (handler instanceof Error) throw handler;
          return { data: handler };
        },
        update: async (args) => {
          calls.update.push(args);
        },
      },
    },
  };
  const context = {
    repo: { owner: 'owner', repo: 'repo' },
    payload: { pull_request: { body } },
  };
  return { calls, core, github, context };
}

(async () => {
  const body = [
    'Summary:',
    'prefix #101',
    'autofix #102',
    'Inline `Closes #103` should be ignored.',
    '```md',
    'Fixes #104',
    '```',
    '~~~',
    'Resolves #105',
    '~~~',
    'Closes: #1',
    'fixes #2',
    'resolved: #3',
    'Closes #4',
    'Closes #5',
    'Closes #6',
    'Closes #7',
  ].join('\n');

  const h = makeHarness(body, {
    1: { state: 'open' },
    2: { state: 'closed' },
    3: { state: 'open', pull_request: {} },
    5: Object.assign(new Error('Forbidden'), { status: 403 }),
    6: new Error('socket hang up'),
    7: { state: 'open' },
  });

  await runScript(h.github, h.context, h.core);

  assert.deepEqual(h.calls.get, [1, 2, 3, 4, 5, 6, 7]);
  assert.deepEqual(
    h.calls.update.map((u) => [u.issue_number, u.state, u.state_reason]),
    [
      [1, 'closed', 'completed'],
      [7, 'closed', 'completed'],
    ]
  );
  assert.equal(h.calls.info.length, 1);
  assert.match(h.calls.info[0], /#3/);
  assert.equal(h.calls.warning.length, 1);
  assert.match(h.calls.warning[0], /#4/);
  assert.equal(h.calls.setFailed.length, 1);
  assert.match(h.calls.setFailed[0], /#5 \(status=403\): Forbidden/);
  assert.match(h.calls.setFailed[0], /#6 \(status=unknown\): socket hang up/);

  const clean = makeHarness('Closes #10', { 10: { state: 'open' } });
  await runScript(clean.github, clean.context, clean.core);
  assert.equal(clean.calls.setFailed.length, 0);
  assert.equal(clean.calls.warning.length, 0);
  assert.deepEqual(clean.calls.update.map((u) => u.issue_number), [10]);

  console.log('[test] All close-issues-on-dev workflow tests passed.');
})().catch((err) => {
  console.error(err);
  process.exit(1);
});
JS
