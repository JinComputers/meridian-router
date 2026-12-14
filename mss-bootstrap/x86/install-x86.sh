#!/bin/sh
# Explicit root enrollment for the exact X86 7.98.4/7.98.7 → 7.98.8 VM candidate.
set -eu
umask 077
PATH=/usr/sbin:/usr/bin:/sbin:/bin
export PATH

helper_sha=3d7166e5baa679310a210d437d4294de822cd6c620378f8611c5e1962939b617
wrapper_sha=f3feee7e32c6b57cd36fbeb8a03db96c215c8ec32d5f9fefd93a9f38be7facdb
stock_init_sha=14188822a34a27538237a07389f958646152c883824e78d97596e82e8a28ca16
old_sha=905f546e46baaee6c2f69e50633e076be79e44ff2414bc0baa88a174f7fbb3f4
legacy_sha=aede131fab44dbe0356ac36619250868f393ef705a0e6d4be881ca09f05b1b13
next_sha=b64f428e2eb887d5c759233d42c42013971df13ed1ff68753caeff0bb45370d0
canonical=/usr/sbin/meridian-panel-bridge
init=/etc/init.d/qwdtt-web
panel=/usr/sbin/qwdtt-web

fail() { printf '%s\n' "$1" >&2; exit 1; }
fail_stage() { code=$1; shift; printf '%s\n' "$1" >&2; exit "$code"; }
checked() {
    [ -f "$2" ] && [ ! -L "$2" ] || return 1
    printf '%s  %s\n' "$1" "$2" | sha256sum -c - >/dev/null
}
no_pending() {
    [ ! -e "$panel.bridge-state/pending" ] && [ ! -L "$panel.bridge-state/pending" ]
}
free_kib() { df -Pk "$1" | awk 'END { if ($4 ~ /^[0-9]+$/) print $4; else exit 1 }'; }

[ "$#" -eq 1 ] || fail 'Укажите каталог проверенных файлов X86.'
[ "$(id -u)" = 0 ] && [ -f /etc/openwrt_release ] ||
    fail 'Установщик рассчитан на OpenWrt X86 и запуск от root.'
source_dir=$(CDPATH= cd -- "$1" && pwd -P) || fail 'Каталог сборки недоступен.'
command -v sha256sum >/dev/null && command -v mktemp >/dev/null || fail 'Не найдены системные утилиты проверки.'
no_pending || fail 'На роутере уже есть незавершённое обновление панели.'

if checked "$next_sha" "$panel" && checked "$wrapper_sha" "$init" &&
   checked "$helper_sha" "$canonical" && checked "$stock_init_sha" /usr/lib/meridian-panel/qwdtt-web; then
    printf '%s\n' 'Панель 7.98.8 и помощник уже установлены.'
    exit 0
fi
( checked "$old_sha" "$panel" || checked "$legacy_sha" "$panel" ) || fail 'Текущая панель не совпадает с проверенной 7.98.7 X86.'
{ checked "$stock_init_sha" "$init" || checked "$wrapper_sha" "$init"; } || fail 'Текущий автозапуск панели не распознан.'

# Allocate the snapshot on the persistent mount, then verify the bytes in the
# private copy. /tmp may be too small on a router and is needed for procd.
available=$(free_kib /usr/sbin) || fail 'Свободное место определить не удалось.'
[ "$available" -ge 32768 ] || fail 'Для установки и отката требуется 32 МиБ на разделе /usr/sbin.'
stage=$(mktemp -d /usr/sbin/.meridian-panel-staging.XXXXXX) || fail 'Не удалось создать каталог установки.'
cleanup() { rm -f "$stage/helper" "$stage/wrapper" "$stage/panel"; rmdir "$stage"; }
trap cleanup EXIT
trap 'exit 1' HUP INT TERM
for name in meridian-panel-bridge-x86 qwdtt-web qwdtt-web-x86-openwrt; do
    [ -f "$source_dir/$name" ] && [ ! -L "$source_dir/$name" ] || fail "Отсутствует обычный файл $name."
done
[ "$(wc -c < "$source_dir/meridian-panel-bridge-x86")" -eq 2824520 ] &&
[ "$(wc -c < "$source_dir/qwdtt-web")" -eq 414 ] &&
[ "$(wc -c < "$source_dir/qwdtt-web-x86-openwrt")" -eq 4130648 ] || fail 'Размер сборки не совпадает с проверенным.'
cp "$source_dir/meridian-panel-bridge-x86" "$stage/helper"
cp "$source_dir/qwdtt-web" "$stage/wrapper"
cp "$source_dir/qwdtt-web-x86-openwrt" "$stage/panel"
checked "$helper_sha" "$stage/helper" && checked "$wrapper_sha" "$stage/wrapper" && checked "$next_sha" "$stage/panel" ||
    fail 'Контрольные суммы комплекта не совпали.'
chmod 0755 "$stage/helper" "$stage/wrapper" "$stage/panel"

identity=$("$stage/helper" core-snapshot) || fail_stage 71 'Управляемое поколение клиента не прошло проверку.'
case "$identity" in ''|*[!0-9a-f]*) fail 'Помощник вернул некорректный снимок клиента.';; esac
[ "${#identity}" -eq 64 ] || fail 'Помощник вернул некорректную длину снимка клиента.'
( umask 022; "$stage/helper" enroll "$stage/helper" "$helper_sha" "$stage/wrapper" "$wrapper_sha" ) || fail_stage 72 'Помощник не установился.'
checked "$helper_sha" "$canonical" && checked "$wrapper_sha" "$init" &&
    checked "$stock_init_sha" /usr/lib/meridian-panel/qwdtt-web || fail 'Не удалось подтвердить установку защиты.'
"$canonical" transition "$stage/panel" "$next_sha" 7.98.8 "$wrapper_sha" || fail_stage 73 'Панель не прошла защищённый переход.'
no_pending && checked "$next_sha" "$panel" || fail 'Итог защищённого перехода не подтверждён.'
printf '%s\n' 'Панель 7.98.8 прошла защищённый переход.'
