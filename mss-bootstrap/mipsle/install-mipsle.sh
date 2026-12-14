#!/bin/sh
# Explicit root enrollment for the exact MIPSLE 7.98.4/7.98.7 → 7.98.8 VM candidate.
set -eu
umask 077
PATH=/usr/sbin:/usr/bin:/sbin:/bin
export PATH

helper_sha=ee4782c08ab7cefc7ce2985d423565dc0425ab82f7a84066157a9ac328af237b
wrapper_sha=f3feee7e32c6b57cd36fbeb8a03db96c215c8ec32d5f9fefd93a9f38be7facdb
stock_init_sha=14188822a34a27538237a07389f958646152c883824e78d97596e82e8a28ca16
old_sha=24cc4771d5079122c29f1175e269ad575f671e2ff5948ecc84287027351b62b1
legacy_sha=fe1bd7ae804506e2312a7f0edc7d0b4e838ed2cebc322a628c06c1f8a65a5dcc
next_sha=1115eeda6c0326ea583dc54f612f36f8169b474e8ca9a61ee102e6b4de6c83bf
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

[ "$#" -eq 1 ] || fail 'Укажите каталог проверенных файлов MIPSLE.'
[ "$(id -u)" = 0 ] && [ -f /etc/openwrt_release ] ||
    fail 'Установщик рассчитан на OpenWrt MIPSLE и запуск от root.'
source_dir=$(CDPATH= cd -- "$1" && pwd -P) || fail 'Каталог сборки недоступен.'
command -v sha256sum >/dev/null && command -v mktemp >/dev/null || fail 'Не найдены системные утилиты проверки.'
no_pending || fail 'На роутере уже есть незавершённое обновление панели.'

if checked "$next_sha" "$panel" && checked "$wrapper_sha" "$init" &&
   checked "$helper_sha" "$canonical" && checked "$stock_init_sha" /usr/lib/meridian-panel/qwdtt-web; then
    printf '%s\n' 'Панель 7.98.8 и помощник уже установлены.'
    exit 0
fi
( checked "$old_sha" "$panel" || checked "$legacy_sha" "$panel" ) || fail 'Текущая панель не совпадает с проверенной 7.98.7 MIPSLE.'
{ checked "$stock_init_sha" "$init" || checked "$wrapper_sha" "$init"; } || fail 'Текущий автозапуск панели не распознан.'

# Allocate the snapshot on the persistent mount, then verify the bytes in the
# private copy. /tmp may be too small on a router and is needed for procd.
available=$(free_kib /usr/sbin) || fail 'Свободное место определить не удалось.'
[ "$available" -ge 32768 ] || fail 'Для установки и отката требуется 32 МиБ на разделе /usr/sbin.'
stage=$(mktemp -d /usr/sbin/.meridian-panel-staging.XXXXXX) || fail 'Не удалось создать каталог установки.'
cleanup() { rm -f "$stage/helper" "$stage/wrapper" "$stage/panel"; rmdir "$stage"; }
trap cleanup EXIT
trap 'exit 1' HUP INT TERM
for name in meridian-panel-bridge-mipsle qwdtt-web qwdtt-web-mipsle-openwrt; do
    [ -f "$source_dir/$name" ] && [ ! -L "$source_dir/$name" ] || fail "Отсутствует обычный файл $name."
done
[ "$(wc -c < "$source_dir/meridian-panel-bridge-mipsle")" -eq 2878444 ] &&
[ "$(wc -c < "$source_dir/qwdtt-web")" -eq 414 ] &&
[ "$(wc -c < "$source_dir/qwdtt-web-mipsle-openwrt")" -eq 4222144 ] || fail 'Размер сборки не совпадает с проверенным.'
cp "$source_dir/meridian-panel-bridge-mipsle" "$stage/helper"
cp "$source_dir/qwdtt-web" "$stage/wrapper"
cp "$source_dir/qwdtt-web-mipsle-openwrt" "$stage/panel"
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
