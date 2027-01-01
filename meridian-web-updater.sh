#!/bin/sh
# Derived from qwdtt-web-updater.sh SHA256
# 0da7784f06ff274fd1f4e91ee5ced259aeb760c3097ca882c78be63541f35bf6.
# Compatible invocation:
#   [--consume] NEWBIN FINALBIN BAKBIN PIDFILE LOGFILE [SHA256]
# A caller-supplied SHA authenticates no source by itself; it proves only that
# the installed bytes match those the caller requested. Legacy calls without a
# digest are accepted syntactically but refused before replacing the old panel.

CONSUME=0
left=$#
while [ "$left" -gt 0 ]; do
    arg=$1; shift
    if [ "$arg" = --consume ]; then CONSUME=1; else set -- "$@" "$arg"; fi
    left=$((left - 1))
done
[ "$#" -ge 5 ] && [ "$#" -le 6 ] || { echo 'invalid updater arguments' >&2; exit 1; }
SOURCE=$1; FINAL=$2; BAKBASE=$3; PIDFILE=$4; LOGFILE=$5; WANT=${6-}
for path in "$SOURCE" "$FINAL" "$BAKBASE" "$PIDFILE" "$LOGFILE"; do
    case "$path" in /*) ;; *) echo 'absolute paths required' >&2; exit 1;; esac
done
[ "$SOURCE" != "$FINAL" ] && [ "$BAKBASE" != "$FINAL" ] && [ "$BAKBASE" != "$SOURCE" ] || exit 1

# Resolve the legacy qwdtt-web alias without replacing the alias itself.
links=0
while [ -L "$FINAL" ] && [ "$links" -lt 5 ]; do
    dest=$(readlink "$FINAL") || exit 1
    case "$dest" in /*) FINAL=$dest;; *) FINAL=${FINAL%/*}/$dest;; esac
    links=$((links+1))
done
[ ! -L "$FINAL" ] && [ "$SOURCE" != "$FINAL" ] || exit 1

for cmd in awk cat chmod cp df grep head kill ln mktemp mv readlink rm rmdir sed sha256sum sleep wc; do
    command -v "$cmd" >/dev/null 2>&1 || { echo "missing required command: $cmd" >&2; exit 1; }
done
if command -v curl >/dev/null 2>&1; then
    fetch_health() { curl --noproxy '*' --fail --silent --show-error --connect-timeout 2 --max-time 3 http://127.0.0.1:8090/healthz 2>/dev/null; }
elif command -v wget >/dev/null 2>&1 && command -v timeout >/dev/null 2>&1; then
    fetch_health() { timeout 3 wget -T 2 -t 1 -q -O - http://127.0.0.1:8090/healthz 2>/dev/null; }
elif command -v wget >/dev/null 2>&1 && command -v busybox >/dev/null 2>&1 && busybox --list 2>/dev/null | grep -qx timeout; then
    fetch_health() { busybox timeout 3 wget -T 2 -t 1 -q -O - http://127.0.0.1:8090/healthz 2>/dev/null; }
else
    echo 'missing bounded HTTP client' >&2
    exit 1
fi
HEALTH_TRIES=${QWDTT_HEALTH_TRIES:-20}
case "$HEALTH_TRIES" in ''|*[!0-9]*) exit 1;; esac
[ "$HEALTH_TRIES" -ge 1 ] && [ "$HEALTH_TRIES" -le 60 ] || exit 1
UPDLOG=$LOGFILE.updater
log() { printf '%s\n' "$1" >> "$UPDLOG"; printf '%s\n' "$1"; }
sha() { sha256sum "$1" 2>/dev/null | awk '{print $1}'; }
valid_sha() { case "$1" in *[!0-9a-f]*|'') return 1;; esac; [ "${#1}" -eq 64 ]; }
valid_version() { case "$1" in ''|*[!a-zA-Z0-9._+-]*) return 1;; esac; [ "${#1}" -le 64 ]; }

# Linux starttime ties a PID to its instance even if the numeric PID is reused.
starttime() {
    line=$(cat "/proc/$1/stat" 2>/dev/null) || return 1
    case "$line" in *') '*) line=${line##*) };; *) return 1;; esac
    set -- $line
    [ "$#" -ge 20 ] || return 1
    shift 19
    case "$1" in ''|*[!0-9]*) return 1;; esac
    printf '%s\n' "$1"
}
process_matches() {
    pid=$1 expected_start=$2 expected_sha=$3
    case "$pid" in ''|*[!0-9]*) return 1;; esac
    [ "$pid" -gt 1 ] && kill -0 "$pid" 2>/dev/null || return 1
    [ "$(starttime "$pid")" = "$expected_start" ] || return 1
    exe=$(readlink "/proc/$pid/exe" 2>/dev/null) || return 1
    if [ "$exe" != "$FINAL" ]; then
        [ "${REPLACED:-0}" = 1 ] && [ "$exe" = "$FINAL (deleted)" ] || return 1
        [ "$expected_sha" = "${OLDSHA:-}" ] || [ "$expected_sha" = "${NEWSHA:-}" ] || return 1
    fi
    [ "$(sha "/proc/$pid/exe")" = "$expected_sha" ] || return 1
    [ "$(starttime "$pid")" = "$expected_start" ]
}

# The reported PID must also own a listening TCP socket on the panel port.
# This prevents another local HTTP service from satisfying the health check.
owns_panel_port() {
    for fd in /proc/"$1"/fd/*; do
        link=$(readlink "$fd" 2>/dev/null) || continue
        inode=$(printf '%s\n' "$link" | sed -n 's/^socket:\[\([0-9][0-9]*\)\]$/\1/p')
        [ -n "$inode" ] || continue
        for table in /proc/net/tcp /proc/net/tcp6; do
            [ -r "$table" ] || continue
            if awk -v n="$inode" '$2 ~ /:1F9A$/ && $4 == "0A" && $10 == n { found=1 } END { exit !found }' "$table"; then return 0; fi
        done
    done
    return 1
}
health_version() {
    hp=$1 hs=$2 hh=$3
    process_matches "$hp" "$hs" "$hh" && owns_panel_port "$hp" || return 1
    body=$(fetch_health) || return 1
    found=$(printf '%s\n' "$body" | awk -v p="$hp" '
        NR == 1 && NF == 4 && $1 == "ok" && $3 ~ /^uptime=/ && $4 == "pid=" p { v=$2 }
        END { if (NR == 1 && v != "") print v; else exit 1 }') || return 1
    valid_version "$found" || return 1
    process_matches "$hp" "$hs" "$hh" && owns_panel_port "$hp" || return 1
    printf '%s\n' "$found"
}
find_service() {
    want_sha=$1 want_version=$2
    FOUND_PID=''; FOUND_START=''; FOUND_VERSION=''
    for proc in /proc/[0-9]*; do
        candidate=${proc#/proc/}
        candidate_exe=$(readlink "$proc/exe" 2>/dev/null) || continue
        case "$candidate_exe" in "$FINAL"|"$FINAL (deleted)") ;; *) continue;; esac
        if [ "$want_sha" = "${NEWSHA:-}" ]; then
            [ "$candidate_exe" = "$FINAL" ] || continue
            [ "$(sha "$FINAL")" = "$want_sha" ] || continue
            [ "$proc/exe" -ef "$FINAL" ] 2>/dev/null || continue
        fi
        candidate_start=$(starttime "$candidate") || continue
        candidate_version=$(health_version "$candidate" "$candidate_start" "$want_sha") || continue
        [ -z "$want_version" ] || [ "$candidate_version" = "$want_version" ] || continue
        FOUND_PID=$candidate FOUND_START=$candidate_start FOUND_VERSION=$candidate_version
        return 0
    done
    return 1
}
wait_any_healthy() {
    expected_hash=$1 expected_version=$2
    tries=0
    while [ "$tries" -lt "$HEALTH_TRIES" ]; do
        find_service "$expected_hash" "$expected_version" && return 0
        sleep 1
        tries=$((tries+1))
    done
    return 1
}
stop_candidates() {
    # A watchdog may have started the same new executable as a second process.
    # Stop only exact candidate executables with their current starttimes.
    for proc in /proc/[0-9]*; do
        candidate=${proc#/proc/}
        candidate_exe=$(readlink "$proc/exe" 2>/dev/null) || continue
        case "$candidate_exe" in "$FINAL"|"$FINAL (deleted)") ;; *) continue;; esac
        candidate_start=$(starttime "$candidate") || continue
        if process_matches "$candidate" "$candidate_start" "$NEWSHA"; then
            stop_exact "$candidate" "$candidate_start" "$NEWSHA" || return 1
        fi
    done
    return 0
}
stop_exact() {
    sp=$1 ss=$2 sh=$3
    process_matches "$sp" "$ss" "$sh" || return 1
    kill "$sp" 2>/dev/null || return 1
    tries=0
    while [ "$tries" -lt 5 ]; do
        process_matches "$sp" "$ss" "$sh" || return 0
        sleep 1
        tries=$((tries+1))
    done
    return 1
}

STAGED=''; PRIVATE_DIR=''; BACKUP=''; OLD_STOPPED=0; REPLACED=0; NEWPID=''; NEWSTART=''; STAGE_FD=0; BACKUP_FD=0
cleanup_safe_parents() {
    # Restrict automatic consumption to the normal Entware directory and
    # decline if any parent could be replaced by an unprivileged writer.
    [ "$final_dir" = /opt/bin ] && [ "$(id -u)" = 0 ] || return 1
    for safe_dir in / /opt /opt/bin; do
        [ -d "$safe_dir" ] && [ ! -L "$safe_dir" ] || return 1
        set -- $(ls -ldn "$safe_dir" 2>/dev/null) || return 1
        [ "${3:-}" = 0 ] || return 1
        case "${1:-}" in d????-??-?) ;; *) return 1 ;; esac
    done
}
cleanup_consumed_source() {
    # --consume is explicit permission to remove the caller's download, but
    # never remove a new file which reused that pathname while we were running.
    [ "$CONSUME" = 1 ] || return 0
    [ "${SOURCE%/*}" = /opt/bin ] || return 0
    case "${SOURCE##*/}" in ''|.|..) return 0 ;; esac
    [ -n "$SOURCE" ] && [ "$SOURCE" != "$FINAL" ] && [ ! -L "$SOURCE" ] && [ -f "$SOURCE" ] || return 0
    [ "/proc/$$/fd/8" -ef "$SOURCE" ] 2>/dev/null || return 0
    [ "$(sha "$SOURCE")" = "$NEWSHA" ] || return 0
    # Rename into our private directory on the same filesystem before the
    # final identity check. If another updater replaced SOURCE just before
    # the rename, its file is retained in quarantine instead of being deleted.
    source_dir=$(CDPATH='' cd -P "${SOURCE%/*}" 2>/dev/null && pwd -P) || return 0
    [ "$source_dir" = "$final_dir" ] && [ "${PRIVATE_DIR%/*}" = /opt/bin ] &&
        cleanup_safe_parents && [ -d "$PRIVATE_DIR" ] && [ ! -L "$PRIVATE_DIR" ] || return 0
    set -- $(ls -ldn "$PRIVATE_DIR" 2>/dev/null) || return 0
    [ "${1:-}:${3:-}" = "drwx------:$(id -u)" ] || return 0
    consumed=$PRIVATE_DIR/consumed-source
    [ ! -e "$consumed" ] && [ ! -L "$consumed" ] || return 0
    mv "$SOURCE" "$consumed" 2>/dev/null || return 0
    if cleanup_safe_parents && [ ! -L "$PRIVATE_DIR" ] && [ ! -L "$consumed" ] && [ -f "$consumed" ] &&
       [ "/proc/$$/fd/8" -ef "$consumed" ] 2>/dev/null && [ "$(sha "$consumed")" = "$NEWSHA" ]; then
        if rm -f "$consumed"; then
            log 'consumed update download removed after confirmed installation'
        else
            log "confirmed installation; download retained in $PRIVATE_DIR"
        fi
    else
        log "unconfirmed download retained for recovery in $PRIVATE_DIR"
    fi
}
cleanup_stage() {
    # A name may have been reused after mv. Unlink only if it still names the
    # original inode held open by this process; otherwise leave it alone.
    if [ -n "$STAGED" ] && [ "$STAGED" != "$FINAL" ] && [ "$STAGED" != "$SOURCE" ] &&
       { { [ "$STAGE_FD" = 1 ] && [ "/proc/$$/fd/9" -ef "$STAGED" ]; } ||
         { [ "$STAGE_FD" = 2 ] && [ "/proc/$$/fd/6" -ef "$STAGED" ]; }; } 2>/dev/null; then
        rm -f "$STAGED"
    fi
    [ -z "$PRIVATE_DIR" ] || rmdir "$PRIVATE_DIR" 2>/dev/null || :
    :
}
backup_valid() {
    [ "$BACKUP_FD" = 1 ] && [ -n "$BACKUP" ] && [ -f "$BACKUP" ] && [ ! -L "$BACKUP" ] &&
        [ "/proc/$$/fd/7" -ef "$BACKUP" ] 2>/dev/null && [ "$(sha "$BACKUP")" = "$OLDSHA" ]
}
cleanup_backup() {
    # This link lives in our private directory. Never chmod it: it is the old
    # executable inode and may still belong to the running old process.
    if [ "$BACKUP_FD" = 1 ] && [ -n "$BACKUP" ] && [ ! -L "$BACKUP" ] && [ "/proc/$$/fd/7" -ef "$BACKUP" ] 2>/dev/null; then
        rm -f "$BACKUP"
    fi
    BACKUP=''
}
abort_untouched() {
    log "REFUSED: $1"
    cleanup_backup
    cleanup_stage
    exit 1
}
rollback() {
    trap '' INT TERM HUP
    if [ "$REPLACED" = 1 ]; then
        # An independently replaced target or changed old inode must not be
        # overwritten or cause us to stop a possibly healthy new service.
        [ "$STAGE_FD" = 2 ] && [ ! -L "$FINAL" ] && [ "/proc/$$/fd/6" -ef "$FINAL" ] 2>/dev/null || { log 'ROLLBACK FAILED: target changed independently'; exit 3; }
        backup_valid || { log 'ROLLBACK FAILED: backup not verified'; exit 3; }
        stop_candidates || { log 'ROLLBACK FAILED: new panel could not be stopped'; exit 3; }
        [ ! -L "$FINAL" ] && [ "/proc/$$/fd/6" -ef "$FINAL" ] 2>/dev/null || { log 'ROLLBACK FAILED: target changed independently'; exit 3; }
        backup_valid || { log 'ROLLBACK FAILED: backup changed during stop'; exit 3; }
        mv -f "$BACKUP" "$FINAL" || { log 'ROLLBACK FAILED: could not restore file'; exit 3; }
        BACKUP=''
        [ -x "$FINAL" ] || { log 'ROLLBACK FAILED: old panel not executable'; exit 3; }
        stop_candidates || { log 'ROLLBACK FAILED: restarted candidate could not be stopped'; exit 3; }
    fi
    [ "$(sha "$FINAL")" = "$OLDSHA" ] || { log 'ROLLBACK FAILED: old digest mismatch'; exit 3; }
    if find_service "$OLDSHA" "$OLDVER"; then
        printf '%s\n' "$FOUND_PID" > "$PIDFILE"
        log 'ROLLBACK VERIFIED: existing old process, socket and HTTP agree'
        cleanup_backup
        cleanup_stage
        exit 2
    fi
    ( trap - INT TERM HUP; exec 6<&- 7<&- 8<&- 9<&-; exec "$FINAL" ) </dev/null >> "$LOGFILE" 2>&1 &
    backpid=$!
    printf '%s\n' "$backpid" > "$PIDFILE"
    if wait_any_healthy "$OLDSHA" "$OLDVER"; then
        printf '%s\n' "$FOUND_PID" > "$PIDFILE"
        log 'ROLLBACK VERIFIED: old executable, PID, socket, version and HTTP agree'
        cleanup_backup
        cleanup_stage
        exit 2
    fi
    log 'ROLLBACK FAILED: old service not verified'; exit 3
}
interrupted() {
    if [ "$OLD_STOPPED" = 1 ]; then
        if [ "$REPLACED" = 0 ] && [ "$(health_version "$OLDPID" "$OLDSTART" "$OLDSHA")" = "$OLDVER" ]; then
            OLD_STOPPED=0
            abort_untouched 'interrupted while old panel was still healthy'
        fi
        rollback
    fi
    abort_untouched 'interrupted before stopping old panel'
}
trap interrupted INT TERM HUP

[ -f "$SOURCE" ] && [ ! -L "$SOURCE" ] && [ -f "$FINAL" ] || abort_untouched 'source or current panel missing or symlinked'
[ "$FINAL" -ef "$FINAL" ] 2>/dev/null || abort_untouched 'inode comparison unavailable'
exec 8< "$SOURCE" || abort_untouched 'cannot hold candidate inode'
[ "/proc/$$/fd/8" -ef "$SOURCE" ] 2>/dev/null || abort_untouched 'candidate changed before verification'
size=$(wc -c < "$SOURCE") || abort_untouched 'candidate size unavailable'
[ "$size" -ge 1000000 ] || abort_untouched 'candidate too small'
head -c 4 "$SOURCE" | grep -q ELF || abort_untouched 'candidate is not ELF'
NEWSHA=$(sha "$SOURCE"); valid_sha "$NEWSHA" || abort_untouched 'candidate digest unavailable'
valid_sha "$WANT" && [ "$NEWSHA" = "$WANT" ] || abort_untouched 'caller candidate digest missing or mismatched'
OLDSHA=$(sha "$FINAL"); valid_sha "$OLDSHA" || abort_untouched 'current digest unavailable'
[ "$NEWSHA" != "$OLDSHA" ] || abort_untouched 'candidate is identical to current panel'
exec 7< "$FINAL" || abort_untouched 'cannot hold current panel inode'
BACKUP_FD=1
[ "/proc/$$/fd/7" -ef "$FINAL" ] 2>/dev/null && [ "$(sha "/proc/$$/fd/7")" = "$OLDSHA" ] || abort_untouched 'current panel changed'
OLDPID=$(cat "$PIDFILE" 2>/dev/null) || abort_untouched 'panel PID file missing'
OLDSTART=$(starttime "$OLDPID") || abort_untouched 'stale panel PID'
OLDVER=$(health_version "$OLDPID" "$OLDSTART" "$OLDSHA") || abort_untouched 'current panel identity or health not verified'

# Stage an independent candidate copy. Hold the old inode as a private
# rollback hardlink, so the input remains independent of the installed file.
final_dir=$(CDPATH='' cd -P "${FINAL%/*}" 2>/dev/null && pwd -P) || abort_untouched 'target directory unresolved'
oldsize=$(wc -c < "$FINAL" | awk '{print $1}') || abort_untouched 'current size unavailable'
size=$(printf '%s\n' "$size" | awk '{print $1}')
case "$oldsize:$size" in *[!0-9:]*|:*|*:) abort_untouched 'invalid file size';; esac
free_kb() {
    dfout=$(df -Pk "$final_dir" 2>/dev/null) || dfout=$(df -k "$final_dir" 2>/dev/null) || return 1
    printf '%s\n' "$dfout" | awk 'NR==2 && NF==6 && $2 ~ /^[0-9]+$/ && $3 ~ /^[0-9]+$/ && $4 ~ /^[0-9]+$/ && $5 ~ /^[0-9]+%$/ {a=$4} END {if(NR!=2 || a=="") exit 1; print a}'
}
# A hardlink on overlayfs may first copy up the whole old file. Reserve that
# space before linking, then measure again before the independent stage copy.
available=$(free_kb) || abort_untouched 'free space unavailable or unclear'
needkb=$(((oldsize + 2097152 + 1023) / 1024))
[ "$available" -ge "$needkb" ] || abort_untouched 'insufficient free space including 2 MiB reserve'
PRIVATE_DIR=$(mktemp -d "$FINAL.rollback.XXXXXXXX") || abort_untouched 'cannot create private update directory'
chmod 0700 "$PRIVATE_DIR" || abort_untouched 'cannot protect update directory'
BACKUP=$PRIVATE_DIR/old
ln "$FINAL" "$BACKUP" || abort_untouched 'cannot hardlink current panel safely'
backup_valid && [ "/proc/$$/fd/7" -ef "$FINAL" ] 2>/dev/null || abort_untouched 'rollback inode or digest changed'
available=$(free_kb) || abort_untouched 'free space unavailable or unclear after backup'
needkb=$(((size + 2097152 + 1023) / 1024))
[ "$available" -ge "$needkb" ] || abort_untouched 'insufficient free space including 2 MiB reserve'
STAGED=$PRIVATE_DIR/panel
exec 9<> "$STAGED" || abort_untouched 'cannot create candidate stage'
STAGE_FD=1
cat <&8 >&9 || abort_untouched 'cannot copy candidate'
[ "/proc/$$/fd/9" -ef "$STAGED" ] 2>/dev/null || abort_untouched 'staged inode changed'
[ "$(sha "$STAGED")" = "$NEWSHA" ] || abort_untouched 'staged digest mismatch'
chmod 0755 "$STAGED" || abort_untouched 'candidate cannot be made executable'
# Acquire the read-only handle before closing the writable descriptor. At
# every signal boundary cleanup retains an inode handle to the private stage.
exec 6< "$STAGED" || abort_untouched 'cannot reopen stage read-only'
[ "/proc/$$/fd/6" -ef "$STAGED" ] 2>/dev/null || abort_untouched 'staged inode changed'
STAGE_FD=2
exec 9>&-
[ "/proc/$$/fd/6" -ef "$STAGED" ] 2>/dev/null && [ "$(sha "$STAGED")" = "$NEWSHA" ] || abort_untouched 'staged inode or digest changed'
backup_valid && [ "/proc/$$/fd/7" -ef "$FINAL" ] 2>/dev/null || abort_untouched 'rollback inode or digest changed before stop'
[ "$(health_version "$OLDPID" "$OLDSTART" "$OLDSHA")" = "$OLDVER" ] || abort_untouched 'old panel changed during preparation'
OLD_STOPPED=1
if ! stop_exact "$OLDPID" "$OLDSTART" "$OLDSHA"; then
    if [ "$(health_version "$OLDPID" "$OLDSTART" "$OLDSHA")" = "$OLDVER" ]; then
        OLD_STOPPED=0
        abort_untouched 'old panel could not be stopped safely'
    fi
    if process_matches "$OLDPID" "$OLDSTART" "$OLDSHA"; then
        log 'ROLLBACK FAILED: old process has not stopped and health is unknown'; exit 3
    fi
    rollback
fi
# If the watchdog restored the old panel while it was being stopped, leave it
# running and retry later rather than attempting an update over a live service.
if find_service "$OLDSHA" "$OLDVER"; then
    printf '%s\n' "$FOUND_PID" > "$PIDFILE"
    OLD_STOPPED=0
    abort_untouched 'watchdog restarted the old panel'
fi
# Signals must not be handled between rename and recording that rename. Shell
# traps run between commands; otherwise a successful mv could be mistaken for
# an untouched target and leave the old service stopped without restoring it.
trap '' INT TERM HUP
if mv -f "$STAGED" "$FINAL"; then
    STAGED=''; REPLACED=1
    trap interrupted INT TERM HUP
else
    trap interrupted INT TERM HUP
    rollback
fi
[ -x "$FINAL" ] || rollback
[ "$(sha "$FINAL")" = "$NEWSHA" ] || rollback
( exec 6<&- 7<&- 8<&- 9<&-; exec "$FINAL" ) </dev/null >> "$LOGFILE" 2>&1 &
NEWPID=$!
printf '%s\n' "$NEWPID" > "$PIDFILE"
if wait_any_healthy "$NEWSHA" ''; then
    [ "$(sha "$FINAL")" = "$NEWSHA" ] || rollback
    [ "/proc/$FOUND_PID/exe" -ef "$FINAL" ] 2>/dev/null || rollback
    [ "$(health_version "$FOUND_PID" "$FOUND_START" "$NEWSHA")" = "$FOUND_VERSION" ] || rollback
    printf '%s\n' "$FOUND_PID" > "$PIDFILE" || rollback
    # The new service is confirmed and the PID is recorded. From here onward
    # an ordinary signal must not trigger rollback after deleting its backup.
    trap '' INT TERM HUP
    log "UPDATED: SHA, PID, socket and HTTP verified; reported version $FOUND_VERSION (no separate expected-version argument)"
    cleanup_backup
    cleanup_consumed_source
    cleanup_stage
    exit 0
fi
rollback
