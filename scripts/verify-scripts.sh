#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

if command -v python3 >/dev/null 2>&1; then
  PYTHON="python3"
elif command -v python >/dev/null 2>&1; then
  PYTHON="python"
else
  echo "FAIL: python3/python not found" >&2
  exit 1
fi

CORE_SCRIPTS=(
  install.sh
  m.sh
  meridian-ctl
  qwdtt-ctl
  meridian-init-entware.sh
  qwdtt-init-entware.sh
  meridian-probe.sh
  qwdtt-probe.sh
  meridian-web-updater.sh
  qwdtt-web-updater.sh
  meridian-web-init-entware.sh
  qwdtt-web-init-entware.sh
  ustanovka-napryamuyu.sh
  ustanovka-antidpi.sh
  ustanovka-route.sh
  ustanovka-dns.sh
)

echo "==> [1/5] Shell syntax checks (sh -n)"
for s in "${CORE_SCRIPTS[@]}"; do
  [ -f "$s" ] || { echo "FAIL: missing script $s" >&2; exit 1; }
  sh -n "$s"
done
echo "OK: ${#CORE_SCRIPTS[@]} core scripts passed sh -n"

echo "==> [2/5] Verifying all 5 meridian-* / qwdtt-* script pairs are byte-identical"
PAIRS=(
  "meridian-ctl:qwdtt-ctl"
  "meridian-init-entware.sh:qwdtt-init-entware.sh"
  "meridian-probe.sh:qwdtt-probe.sh"
  "meridian-web-updater.sh:qwdtt-web-updater.sh"
  "meridian-web-init-entware.sh:qwdtt-web-init-entware.sh"
)
for pair in "${PAIRS[@]}"; do
  a="${pair%%:*}"
  b="${pair##*:}"
  if ! cmp -s "$a" "$b"; then
    echo "FAIL: $a and $b differ!" >&2
    exit 1
  fi
  echo "  OK: $a == $b"
done

echo "==> [3/5] Checking zero unguarded BusyBox 'wget -T' calls (NC-1913 guard)"
"$PYTHON" -IB - "${CORE_SCRIPTS[@]}" <<'PY'
import pathlib, re, sys

bad = []
for rel in sys.argv[1:]:
    for lineno, line in enumerate(pathlib.Path(rel).read_text(encoding="utf-8", errors="replace").splitlines(), 1):
        stripped = line.lstrip()
        if stripped.startswith("#") or "# bb-ok:" in line:
            continue
        # Strip benign label strings (e.g. "wget без -T") so real flags on the same line are still checked.
        cleaned = line.replace('"wget без -T"', '').replace('= "wget -T"', '')
        if re.search(r'\bwget\b[^\n#]*\s-T(?:\b|\d)', cleaned):
            bad.append(f"{rel}:{lineno}: {line.strip()}")

if bad:
    print("FAIL: unguarded BusyBox 'wget -T' found:", file=sys.stderr)
    for item in bad:
        print(f"  {item}", file=sys.stderr)
    sys.exit(1)
print("OK: zero unguarded 'wget -T' calls in core scripts")
PY

echo "==> [4/5] Static guards: install.sh (no sed -i on CONF_FILE) & init (non-empty PASSWORD/PEER)"
"$PYTHON" -IB - <<'PY'
import pathlib, re, sys

install_text = pathlib.Path("install.sh").read_text(encoding="utf-8", errors="replace")
for lineno, line in enumerate(install_text.splitlines(), 1):
    if line.lstrip().startswith("#"):
        continue
    if "sed -i" in line and "CONF_FILE" in line:
        sys.exit(f"FAIL: install.sh:{lineno} uses sed -i on CONF_FILE: {line.strip()}")

init_text = pathlib.Path("meridian-init-entware.sh").read_text(encoding="utf-8", errors="replace")
guard_pos = init_text.find('if [ -z "${PASSWORD:-}" ] || [ -z "${PEER:-}" ]; then')
bin_pos = init_text.find('"$BIN" -mode raw')
if guard_pos == -1:
    sys.exit("FAIL: meridian-init-entware.sh missing non-empty PASSWORD/PEER guard")
if bin_pos == -1 or guard_pos > bin_pos:
    sys.exit("FAIL: meridian-init-entware.sh PASSWORD/PEER guard must run before launching $BIN")

print("OK: install.sh and meridian-init-entware.sh guards passed")
PY

echo "==> [5/5] Contract testing meridian-ctl validators & set_conf against scripts/ctl-contract.json"
CONTRACT_JSON="$ROOT/scripts/ctl-contract.json"
[ -f "$CONTRACT_JSON" ] || { echo "FAIL: missing $CONTRACT_JSON" >&2; exit 1; }

TMPDIR_SC="$(mktemp -d)"
trap 'rm -rf "$TMPDIR_SC"' EXIT
SET_CONF_FN="$TMPDIR_SC/set_conf.sh"
sed -n '/^set_conf()/,/^}/p' meridian-ctl > "$SET_CONF_FN"
if [ ! -s "$SET_CONF_FN" ]; then
  echo "FAIL: could not extract set_conf() from meridian-ctl" >&2
  exit 1
fi
sh -n "$SET_CONF_FN"

DISPATCH_SH="$TMPDIR_SC/ctl_dispatch.sh"
{
  printf '%s\n' '#!/bin/sh'
  printf '%s\n' 'CONF="$1"'
  printf '%s\n' 'ACTION="$2"'
  printf '%s\n' 'VAL_FILE="$3"'
  printf '%s\n' 'VAL="$(cat "$VAL_FILE"; printf x)"'
  printf '%s\n' 'VAL="${VAL%x}"'
  printf '%s\n' 'set -- "$ACTION" "$VAL"'
  printf '%s\n' '. "$SET_CONF_FN"'
  printf '%s\n' 'apply() { :; }'
  printf '%s\n' 'case "$1" in'
  sed -n '/^hashes)/,/^mode)/{/^mode)/d;p}' meridian-ctl
  printf '%s\n' '*) echo "unknown action: $1" >&2; exit 2 ;;'
  printf '%s\n' 'esac'
} > "$DISPATCH_SH"
sh -n "$DISPATCH_SH"

CONF_TMP="$TMPDIR_SC/meridian.conf"
VAL_TMP="$TMPDIR_SC/val.bin"
printf 'PEER="1.2.3.4:443"\n' > "$CONF_TMP"

SET_CONF_FN="$SET_CONF_FN" "$PYTHON" -IB - "$CONTRACT_JSON" "$DISPATCH_SH" "$CONF_TMP" "$VAL_TMP" <<'PY'
import json, os, pathlib, subprocess, sys

contract_path, dispatch_sh, conf_path, val_path = sys.argv[1:5]
cases = json.loads(pathlib.Path(contract_path).read_text(encoding="utf-8"))
if not cases:
    sys.exit("FAIL: ctl-contract.json is empty")

key_for = {
    "hashes": "VK_HASHES",
    "n": "N",
    "server": "PEER",
    "delay": "DELAY_MIN",
}
env = os.environ.copy()
failures = []
for tc in cases:
    action, val, want, note = tc["action"], tc["value"], tc["valid"], tc.get("note", "")
    pathlib.Path(conf_path).write_text('PEER="1.2.3.4:443"\n', encoding="utf-8")
    # Pass raw value via file (not argv) so MSYS2/Win32 cannot mangle quotes, CR, or LF.
    pathlib.Path(val_path).write_bytes(val.encode("utf-8"))
    res = subprocess.run(
        ["sh", dispatch_sh, conf_path, action, val_path],
        env=env,
        capture_output=True,
        text=True,
        encoding="utf-8",
        errors="replace",
    )
    got = (res.returncode == 0)
    if got != want:
        failures.append(
            f"action={action!r} value={val!r} [{note}]: got valid={got} (rc={res.returncode}), want {want} | stderr={res.stderr.strip()!r}"
        )
    elif want:
        conf_text = pathlib.Path(conf_path).read_text(encoding="utf-8")
        expected_line = f'{key_for[action]}="{val}"'
        if expected_line not in conf_text.splitlines():
            failures.append(
                f"action={action!r} value={val!r} [{note}]: accepted but missing {expected_line!r} in conf: {conf_text!r}"
            )

if failures:
    print("FAIL: meridian-ctl contract mismatches:", file=sys.stderr)
    for f in failures:
        print(f"  {f}", file=sys.stderr)
    sys.exit(1)
print(f"OK: {len(cases)} contract cases matched meridian-ctl validators & set_conf")
PY

sh -c '
  CONF="$1"
  . "$2"
  bad=0
  for name in dollar backtick backslash dquote newline cr; do
    case "$name" in
      dollar)    val='\''a$b'\'' ;;
      backtick)  val='\''a`b'\'' ;;
      backslash) val='\''a\b'\'' ;;
      dquote)    val='\''a"b'\'' ;;
      newline)   val="$(printf "a\nb")" ;;
      cr)        val="$(printf "a\rb")" ;;
    esac
    if set_conf TEST_KEY "$val" 2>/dev/null; then
      echo "FAIL: set_conf accepted dangerous value ($name)" >&2
      bad=1
    fi
  done
  [ "$bad" -eq 0 ] || exit 1
  set_conf TEST_KEY "safe-value_123"
  grep -qx '\''TEST_KEY="safe-value_123"'\'' "$CONF" || {
    echo "FAIL: set_conf did not write safe value" >&2
    exit 1
  }
' _ "$CONF_TMP" "$SET_CONF_FN"
echo "OK: set_conf rejects metacharacters (\$, \`, \\, \", LF, CR) and accepts safe values"

echo "ALL meridian-router CHECKS PASSED"
