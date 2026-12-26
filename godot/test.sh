#!/usr/bin/env bash
# 1010! Bombliss 3D (Godot 4.7) — Headless Test Suite
set -euo pipefail
GODOT=${GODOT:-/opt/godot/Godot_v4.7-stable_linux.x86_64}
cd "$(dirname "$0")"

run_checked() {
  local label="$1"
  shift
  local log
  log=$(mktemp)
  set +e
  "$@" >"$log" 2>&1
  local rc=$?
  set -e
  cat "$log" | grep -Ev '^Godot Engine|^$|ObjectDB instances|resources still in use|cleanup \(core|clear \(core' || true
  if grep -qE 'SCRIPT ERROR|Parse Error' "$log"; then
    echo "!! FAILED ($label): SCRIPT ERROR or Parse Error detected"
    rm -f "$log"
    exit 1
  fi
  rm -f "$log"
  if [ $rc -ne 0 ]; then
    echo "!! FAILED ($label): exit code $rc"
    exit $rc
  fi
}

echo "=== 1. Font coverage (4 langs x 111 keys, 0 missing) ==="
/usr/bin/python3 tools/check_font_coverage.py

echo "=== 2. Canon rules parity (7 traces, 470 snapshots vs ref/parity_expected_v12.json) ==="
run_checked "parity_dump" "$GODOT" --headless --path . --script tests/parity_dump.gd -- "$(pwd)/../ref/parity_expected_v12.json" /tmp/bl_gd_parity.json
/usr/bin/python3 - <<'PY'
import json, math, sys
exp = json.load(open("../ref/parity_expected_v12.json"))
got = json.load(open("/tmp/bl_gd_parity.json"))
diffs = []
def cmp(a, b, path):
    if type(a) != type(b):
        if isinstance(a, (int, float)) and isinstance(b, (int, float)) and not isinstance(a, bool) and not isinstance(b, bool):
            if math.isclose(float(a), float(b), rel_tol=1e-12, abs_tol=1e-12):
                return
        diffs.append(f"{path}: type {type(a).__name__}({a}) != {type(b).__name__}({b})")
        return
    if isinstance(a, dict):
        ka, kb = set(a.keys()), set(b.keys())
        if ka != kb:
            diffs.append(f"{path}: keys {ka - kb} / {kb - ka}")
            return
        for k in sorted(ka):
            cmp(a[k], b[k], f"{path}.{k}")
    elif isinstance(a, list):
        if len(a) != len(b):
            diffs.append(f"{path}: len {len(a)} != {len(b)}")
            return
        for i, (x, y) in enumerate(zip(a, b)):
            cmp(x, y, f"{path}[{i}]")
    elif isinstance(a, float):
        if not math.isclose(a, b, rel_tol=1e-12, abs_tol=1e-12):
            diffs.append(f"{path}: {a} != {b}")
    else:
        if a != b:
            diffs.append(f"{path}: {a!r} != {b!r}")

cmp(exp["meta"], got["meta"], "meta")
cmp(exp["rng5"], got["rng5"], "rng5")
snaps = 0
for ti, (et, gt) in enumerate(zip(exp["traces"], got["traces"])):
    snaps += len(et["snaps"])
    cmp(et["snaps"], gt["snaps"], f"trace[{ti}:{et['difficulty']}:{et['seed']}]")
print(f"PARITY: traces={len(exp['traces'])} snapshots={snaps} mismatches={len(diffs)}")
for d in diffs[:15]:
    print("  DIFF:", d)
sys.exit(1 if diffs else 0)
PY

echo "=== 3. Selftest (>= 70 checks) ==="
run_checked "selftest" "$GODOT" --headless --path . --script tests/test_selftest.gd

echo "=== 4. UI flow (title, game, score, pause, quit confirm, gameover, custom, guide, 4 langs) ==="
run_checked "test_ui" "$GODOT" --headless --path . --script tests/test_ui.gd

echo "=== 5. Input injection (touch, drag, mouse, keyboard, gamepad) ==="
run_checked "test_input" "$GODOT" --headless --path . --script tests/test_input.gd

echo "=== 6. Random seed & --seed=7 reproducibility ==="
/usr/bin/python3 tools/check_random_deal.py "$GODOT"

echo "=== 7. Strings verbatim match vs pack/i18n/strings.json ==="
diff -q assets/strings.json ../pack/i18n/strings.json && echo "strings.json verbatim OK"

echo
echo "ALL TESTS PASSED"
