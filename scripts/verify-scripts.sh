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

echo "==> [5/5] Smoke testing meridian-ctl set_conf rejects shell metacharacters"
TMPDIR_SC="$(mktemp -d)"
trap 'rm -rf "$TMPDIR_SC"' EXIT
SET_CONF_FN="$TMPDIR_SC/set_conf.sh"
sed -n '/^set_conf()/,/^}/p' meridian-ctl > "$SET_CONF_FN"
if [ ! -s "$SET_CONF_FN" ]; then
  echo "FAIL: could not extract set_conf() from meridian-ctl" >&2
  exit 1
fi
sh -n "$SET_CONF_FN"

CONF_TMP="$TMPDIR_SC/meridian.conf"
printf 'PEER="1.2.3.4:443"\n' > "$CONF_TMP"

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
