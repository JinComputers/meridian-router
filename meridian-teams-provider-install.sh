#!/bin/sh
set -eu
[ "$(id -u)" = 0 ] || exit 1
[ "$#" = 3 ] || exit 2
PLATFORM=$1 ARCH=$2 BASE_URLS=$3
case "$PLATFORM" in openwrt) ;; *) exit 2 ;; esac
case "$ARCH" in arm64|armv7|mips|mipsle|mips64|x86|x86_64) ;; *) exit 2 ;; esac
case "$BASE_URLS" in
    http://*|https://*) ;;
    *) exit 2 ;;
esac
case "$BASE_URLS" in *[!A-Za-z0-9._:/-]*) exit 2 ;; esac
INITD_ENTWARE_DIR=/opt/etc/init.d
say() { printf '%s\n' "$1"; }
run_limited() {
    _rl_sec=$1; shift
    "$@" &
    _rl_p=$!
    ( sleep "$_rl_sec"; kill "$_rl_p" 2>/dev/null || : ) &
    _rl_w=$!
    _rl_rc=0
    wait "$_rl_p" 2>/dev/null || _rl_rc=$?
    kill "$_rl_w" 2>/dev/null || :
    wait "$_rl_w" 2>/dev/null || :
    return "$_rl_rc"
}
dl() {
    if command -v curl >/dev/null 2>&1; then
        curl --noproxy '*' --proto '=https,http' --connect-timeout 5 --max-time 40 --fail --silent --show-error -o "$1" "$2"
    elif command -v timeout >/dev/null 2>&1; then
        timeout 40 wget -q -O "$1" "$2"
    else
        run_limited 40 wget -q -O "$1" "$2"
    fi
}

TEAMS_COLLECT_VERSION=1.0.0-panel-a5eb5adf-lab
teams_release_file() {
	case "$1" in
		arm64) echo "4bf510e663e45fc9c97cd92a25987b739ee852944e414695e78f9e7dd5019ed6 1837124" ;;
		armv7) echo "b15bb054f99af0ac3c65e130c8b422a7a608d341eef96a7d714fba9e1e128657 1858560" ;;
		mips) echo "76d68e9224e26c78a9d788b274ebb2ac96fd900823e8e719184dc41f96abbd5d 1814896" ;;
		mips64) echo "c826fef06115134e786c4dd8f905bf2e32b94c23ea4e6fe15d8dae27b8fe17d5 7405752" ;;
		mipsle) echo "97f384f5e429f06720505e691662d3db8c7c3a9e4d96502496f10705334dc0af 1846084" ;;
		x86) echo "3ec07fbdba3869e211e0acece63765e4f4553cc90e7bb9b4b504ea5b63efcb61 1993116" ;;
		x86_64) echo "eaf4d0257f2bbed36d3a14ca9d9a33929344cd136156476238eff1302451ae53 2131708" ;;
		*) return 1 ;;
	esac
}
teams_release_init() {
	case "$1" in
		openwrt) echo "eb8e9f68753b66b6cc422c6d39dd8d2943e10c872cb422eec97d8eec87dc5b13" ;;
		*) return 1 ;;
	esac
}

# Install the Teams collector alongside a fresh or existing Meridian setup.
# Keep manually installed collectors and their configuration intact.
install_teams_provider() (
	teams_start=${1:-disabled}
	teams_marker=/etc/meridian/.teams-managed-ready
	teams_core_cfg=/etc/qwdtt/qwdtt.conf
	teams_stopdir=/etc/meridian/.teams-stop
	case "$teams_start" in disabled|enabled) ;; *) exit 1 ;; esac
	case "$PLATFORM" in
		openwrt)
			teams_bin=/usr/sbin/vk-teams-collect
			teams_cfg=/etc/meridian/vk-teams-provider.json
			teams_init=/etc/init.d/meridian-vk-teams
			teams_init_kind=openwrt
			;;
		entware)
			teams_bin=/opt/sbin/vk-teams-collect
			teams_cfg=/opt/etc/meridian/vk-teams-provider.json
			teams_init=$INITD_ENTWARE_DIR/S99vk-teams
			teams_init_kind=entware
			[ -d "$INITD_ENTWARE_DIR" ] || exit 1
			;;
		*) exit 1 ;;
	esac

    teams_secure_dir() {
        [ -d "$1" ] && [ ! -L "$1" ] || return 1
        meta=$(ls -ldn "$1" 2>/dev/null | awk '{print $1, $3, $4}') || return 1
        case "$meta" in 'drwxr-xr-x 0 0'|'drwx------ 0 0') return 0 ;; *) return 1 ;; esac
    }
    teams_secure_file() {
        [ -f "$1" ] && [ ! -L "$1" ] || return 1
        meta=$(ls -ldn "$1" 2>/dev/null | awk '{print $1, $3, $4}') || return 1
        case "$2:$meta" in 'private:-rw------- 0 0'|'exec:-rwxr-xr-x 0 0'|'exec:-rwx------ 0 0') return 0 ;; *) return 1 ;; esac
    }
    teams_digest() {
        result=$(sha256sum "$1" 2>/dev/null) || return 1; result=${result%% *}
        case "$result" in ''|*[!0123456789abcdef]*) return 1 ;; esac
        [ "${#result}" = 64 ] || return 1
        printf '%s' "$result"
    }
    teams_marker_matches() {
        for d in /etc /etc/meridian /etc/qwdtt /usr /usr/sbin /etc/init.d; do teams_secure_dir "$d" || return 1; done
        teams_secure_file "$teams_marker" private && teams_secure_file "$teams_bin" exec &&
            teams_secure_file "$teams_init" exec && teams_secure_file "$teams_cfg" private &&
            teams_secure_file "$teams_core_cfg" private || return 1
        [ "$(wc -l < "$teams_marker")" -eq 5 ] || return 1
        [ "$(sed -n '1p' "$teams_marker")" = meridian-openwrt-teams-v1 ] || return 1
        marker_bin=$(teams_digest "$teams_bin") || return 1
        marker_init=$(teams_digest "$teams_init") || return 1
        marker_cfg=$(teams_digest "$teams_cfg") || return 1
        marker_core=$(teams_digest "$teams_core_cfg") || return 1
        [ "$(sed -n '2p' "$teams_marker")" = "$marker_bin" ] &&
        [ "$(sed -n '3p' "$teams_marker")" = "$marker_init" ] &&
        [ "$(sed -n '4p' "$teams_marker")" = "$marker_cfg" ] &&
        [ "$(sed -n '5p' "$teams_marker")" = "$marker_core" ]
    }
	if [ -x "$teams_bin" ] && [ -f "$teams_cfg" ] && [ -x "$teams_init" ] &&
	   [ ! -L "$teams_bin" ] && [ ! -L "$teams_cfg" ] && [ ! -L "$teams_init" ] &&
	   [ "$(ls -ldn "$teams_cfg" | awk '{print $1, $3}')" = '-rw------- 0' ]; then
		# A pre-existing instance is not proof that this release is installed.
		# Unknown instances are preserved; an upgrade needs a separate journal.
		command -v sha256sum >/dev/null 2>&1 || exit 3
		teams_metadata=$(teams_release_file "$ARCH") || exit 3
		set -- $teams_metadata
		[ "$#" -eq 2 ] || exit 3
		teams_expected_hash=$1
		teams_expected_size=$2
		teams_expected_init=$(teams_release_init "$teams_init_kind") || exit 3
		teams_current_hash=$(sha256sum "$teams_bin" | awk '{print $1}') || exit 3
		teams_current_init=$(sha256sum "$teams_init" | awk '{print $1}') || exit 3
		teams_current_size=$(wc -c < "$teams_bin") || exit 3
		if [ "$teams_current_hash" = "$teams_expected_hash" ] &&
		   [ "$teams_current_size" -eq "$teams_expected_size" ] &&
		   [ "$teams_current_init" = "$teams_expected_init" ] &&
		   [ "$("$teams_bin" -version 2>/dev/null)" = "$TEAMS_COLLECT_VERSION" ]; then
			if teams_marker_matches && "$teams_init" running teams >/dev/null 2>&1; then
				say "Установлен проверенный сборщик VK Teams"
				exit 0
			fi
			say "Существующий сборщик сохранён; его готовность не подтверждена"
			exit 3
		fi
		say "Имеющийся сборщик сохранён; его обновление ещё не подтверждено"
		exit 3
	fi
	if [ -f /var/run/meridian/vk-teams.json ] && [ ! -L /var/run/meridian/vk-teams.json ] &&
	   [ "$(ls -ldn /var/run/meridian/vk-teams.json | awk '{print $1, $3}')" = '-rw------- 0' ]; then
		say "Имеющаяся выдача VK Teams сохранена; версия сборщика неизвестна"
		exit 3
	fi
	for teams_path in "$teams_bin" "$teams_cfg" "$teams_init" "$teams_marker" "$teams_stopdir" /var/run/meridian/vk-teams.json; do
		if [ -e "$teams_path" ] || [ -L "$teams_path" ]; then
			say "Сохранены файлы имеющегося сборщика VK Teams"
			exit 1
		fi
	done

	teams_metadata=$(teams_release_file "$ARCH") || exit 1
	set -- $teams_metadata
	[ "$#" -eq 2 ] || exit 1
	teams_hash=$1
	teams_size=$2
	teams_init_hash=$(teams_release_init "$teams_init_kind") || exit 1
	command -v sha256sum >/dev/null 2>&1 || exit 1
	teams_bindir=$(dirname "$teams_bin")
	teams_confdir=$(dirname "$teams_cfg")
	teams_initdir=$(dirname "$teams_init")
	mkdir -p "$teams_bindir" "$teams_confdir" || exit 1
	[ ! -L "$teams_bindir" ] && [ ! -L "$teams_confdir" ] && [ ! -L "$teams_initdir" ] || exit 1
	teams_free=$(df -k "$teams_bindir" | awk 'NR==2 {print $4}')
	case "$teams_free" in ''|*[!0-9]*) exit 1 ;; esac
	[ "$teams_free" -ge "$(((teams_size + 1023) / 1024 + 3072))" ] || {
		say "Мало места для сборщика VK Teams"
		exit 1
	}

	umask 077
	teams_stage=$(mktemp -d "$teams_bindir/.meridian-teams.XXXXXX") || exit 1
	teams_stage_cfg=
	teams_stage_init=
	teams_stage_marker=
	teams_marker_linked=0
	teams_bin_linked=0
	teams_cfg_linked=0
	teams_init_linked=0
	teams_service_touched=0
	teams_committed=0
	teams_remove_owned_link() {
		[ -f "$1" ] && [ ! -L "$1" ] && [ -f "$2" ] &&
			[ "$(ls -i "$1" | awk '{print $1}')" = "$(ls -i "$2" | awk '{print $1}')" ] &&
			rm -f "$1"
	}
	teams_install_cleanup() {
		if [ "$teams_committed" -eq 0 ]; then
			teams_cleanup_uncertain=0
			if [ "$teams_service_touched" -eq 1 ] && [ -f "$teams_init" ] &&
			   [ "$(ls -i "$teams_init" | awk '{print $1}')" = "$(ls -i "$teams_stage_init" | awk '{print $1}')" ]; then
				"$teams_init" stop >/dev/null 2>&1 || teams_cleanup_uncertain=1
				ubus list service >/dev/null 2>&1 || teams_cleanup_uncertain=1
				if "$teams_init" running teams >/dev/null 2>&1; then teams_cleanup_uncertain=1; fi
				if [ "$teams_cleanup_uncertain" = 0 ] && [ "$teams_init_kind" = openwrt ]; then "$teams_init" disable >/dev/null 2>&1 || teams_cleanup_uncertain=1; fi
			fi
			if [ "$teams_cleanup_uncertain" = 0 ]; then
				[ "$teams_marker_linked" -eq 0 ] || teams_remove_owned_link "$teams_marker" "$teams_stage_marker"
				[ "$teams_init_linked" -eq 0 ] || teams_remove_owned_link "$teams_init" "$teams_stage_init"
				[ "$teams_cfg_linked" -eq 0 ] || teams_remove_owned_link "$teams_cfg" "$teams_stage_cfg"
				[ "$teams_bin_linked" -eq 0 ] || teams_remove_owned_link "$teams_bin" "$teams_stage/bin"
			else
				say "Остановка сборщика не подтверждена; его файлы сохранены"
			fi
		fi
		rm -f "$teams_stage/bin" "$teams_stage/target" "$teams_stage_cfg" "$teams_stage_init" "$teams_stage_marker"
		rmdir "$teams_stage" || true
	}
	trap teams_install_cleanup EXIT
	trap 'exit 1' HUP INT TERM
	teams_stage_init=$(mktemp "$teams_initdir/.meridian-teams-init.XXXXXX") || exit 1
	teams_stage_cfg=$(mktemp "$teams_confdir/.meridian-teams-config.XXXXXX") || exit 1
	rm -f "$teams_stage_cfg" || exit 1
	teams_download() {
		for teams_base in $BASE_URLS; do
			rm -f "$teams_stage/target" || return 1
			if DL_LIMIT=40 dl "$teams_stage/target" "${teams_base%/}/teams-collect/$TEAMS_COLLECT_VERSION/$1" &&
				[ -f "$teams_stage/target" ] &&
				{ [ -z "$2" ] || [ "$(wc -c < "$teams_stage/target")" -eq "$2" ]; } &&
				printf '%s  %s\n' "$1" "$teams_stage/target" | sha256sum -c - >/dev/null 2>&1; then
				return 0
			fi
		done
		return 1
	}
	teams_download "$teams_hash" "$teams_size" || exit 1
	mv "$teams_stage/target" "$teams_stage/bin" && chmod 755 "$teams_stage/bin" || exit 1
	[ "$("$teams_stage/bin" -version 2>/dev/null)" = "$TEAMS_COLLECT_VERSION" ] || exit 1
	teams_download "$teams_init_hash" "" || exit 1
	cat "$teams_stage/target" > "$teams_stage_init" && chmod 755 "$teams_stage_init" || exit 1
	set -- -mode provision-config -config "$teams_stage_cfg"
	if [ "$teams_start" = enabled ]; then set -- "$@" -provision-enabled; fi
	"$teams_stage/bin" "$@" >/dev/null 2>&1 || exit 1
	ln "$teams_stage/bin" "$teams_bin" || exit 1
	teams_bin_linked=1
	ln "$teams_stage_cfg" "$teams_cfg" || exit 1
	teams_cfg_linked=1
	ln "$teams_stage_init" "$teams_init" || exit 1
	teams_init_linked=1
	if [ "$teams_start" = enabled ]; then
		for d in /etc /etc/meridian /etc/qwdtt /usr /usr/sbin /etc/init.d; do teams_secure_dir "$d" || exit 1; done
		teams_secure_file "$teams_core_cfg" private && teams_secure_file "$teams_cfg" private &&
			teams_secure_file "$teams_bin" exec && teams_secure_file "$teams_init" exec || exit 1
		[ ! -e "$teams_stopdir" ] && [ ! -L "$teams_stopdir" ] || exit 1
		"$teams_bin" -mode config-check -config "$teams_cfg" >/dev/null 2>&1 || exit 1
		marker_bin=$(teams_digest "$teams_bin") || exit 1
		marker_init=$(teams_digest "$teams_init") || exit 1
		marker_cfg=$(teams_digest "$teams_cfg") || exit 1
		marker_core=$(teams_digest "$teams_core_cfg") || exit 1
		teams_stage_marker=$(mktemp "$teams_confdir/.teams-ready.XXXXXX") || exit 1
		chmod 600 "$teams_stage_marker" || exit 1
		printf '%s\n%s\n%s\n%s\n%s\n' meridian-openwrt-teams-v1 \
			"$marker_bin" "$marker_init" "$marker_cfg" "$marker_core" > "$teams_stage_marker" || exit 1
		ln "$teams_stage_marker" "$teams_marker" || exit 1
		teams_marker_linked=1
		teams_marker_matches || exit 1
		# A partially durable marker fails closed via the init's exact content checks.
		sync
		teams_service_touched=1
		if [ "$teams_init_kind" = openwrt ]; then
			"$teams_init" enable || exit 1
		fi
		"$teams_init" start || exit 1
		teams_wait=0
		while ! "$teams_init" running teams >/dev/null 2>&1; do
			teams_wait=$((teams_wait+1)); [ "$teams_wait" -lt 6 ] || exit 1; sleep 1
		done
		teams_marker_matches || exit 1
	fi
	teams_committed=1
	say "Сборщик VK Teams установлен"
)

# Only installations with an existing update journal are handed to the panel.
# Its regular transaction checks live eligibility, file hashes and recovery.
teams_managed_platform() {
	case "$PLATFORM:$INSTALL_DIR:$CONF_DIR" in
		openwrt:/usr/sbin:/etc/qwdtt)
			[ -d /usr/lib/meridian-ota ] || [ -L /usr/lib/meridian-ota ] ||
				[ -e "$CONF_DIR/.meridian-direct-mode" ] || [ -L "$CONF_DIR/.meridian-direct-mode" ]
			;;
		entware:/opt/bin:/opt/etc/qwdtt)
			for teams_history in "$CONF_DIR/.meridian-direct-mode" \
				"$CONF_DIR/.meridian-entware-kit/installed" "$CONF_DIR/.meridian-entware-kit/pending" \
				"$CONF_DIR/.meridian-entware-teams-kit/installed" "$CONF_DIR/.meridian-entware-teams-kit/pending"; do
				if [ -e "$teams_history" ] || [ -L "$teams_history" ]; then return 0; fi
			done
			return 1
			;;
		*) return 1 ;;
	esac
}

install_managed_teams() (
	teams_panel="$INSTALL_DIR/meridian-web"
	[ -x "$teams_panel" ] || teams_panel="$INSTALL_DIR/qwdtt-web"
	[ -x "$teams_panel" ] || exit 1
	[ "$("$teams_panel" --direct-kit-teams-contract)" = 'teams40-v1' ] || exit 1
	"$teams_panel" --direct-kit-teams-install
)

# SOURCE-ONLY TEST CANDIDATE. Activation must be coordinated with qwdtt STOP.
install_teams_provider enabled
