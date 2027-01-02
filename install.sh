#!/bin/sh
# LAB gate: only a previously reviewed, installed panel may run the one-slot
# transaction. Unknown layouts and a clean device are refused without writes.
# No credentials, grant, route or service are read or changed by this gate.
teams_one_slot_gate() (
    PATH=/usr/bin:/bin:/usr/sbin:/sbin:/opt/bin:/opt/sbin
    export PATH
    LC_ALL=C
    export LC_ALL

    teams_gate_fail() { echo 'UNAVAILABLE' >&2; exit 1; }
    teams_gate_owned() {
        [ -e "$1" ] || [ -L "$1" ] || return 1
        _teams_gate_ls=$(ls -ldn "$1" 2>/dev/null) || return 1
        printf '%s\n' "$_teams_gate_ls" | awk -v k="$2" '
            length($1)==10 && substr($1,1,1)==k && $3==0 &&
            (k=="l" || (substr($1,6,1)!="w" && substr($1,9,1)!="w" && $1 !~ /[sStT]/)) {ok=1}
            END {exit !ok}'
    }
    teams_gate_dir() { [ -d "$1" ] && [ ! -L "$1" ] && teams_gate_owned "$1" d; }
    [ "$(id -u 2>/dev/null)" = 0 ] || teams_gate_fail
    if [ -f /etc/openwrt_release ] && { [ -x /sbin/procd ] || [ -x /usr/sbin/procd ]; }; then
        # A simultaneous Entware installation is ambiguous.
        for _teams_gate_foreign in /opt/bin/qwdtt /opt/bin/meridian /opt/bin/qwdtt-web /opt/bin/meridian-web /opt/etc/init.d/S99qwdtt; do
            { [ ! -e "$_teams_gate_foreign" ] && [ ! -L "$_teams_gate_foreign" ]; } || teams_gate_fail
        done
        _teams_gate_platform=openwrt
        _teams_gate_bin=/usr/sbin
        teams_gate_dir /usr && teams_gate_dir /usr/sbin || teams_gate_fail
    elif [ -d /opt/etc/init.d ] && [ -d /opt/bin ]; then
        _teams_gate_platform=entware
        _teams_gate_bin=/opt/bin
        teams_gate_dir /opt && teams_gate_dir /opt/bin || teams_gate_fail
    else
        teams_gate_fail
    fi

    command -v sha256sum >/dev/null 2>&1 || teams_gate_fail
    command -v readlink >/dev/null 2>&1 || teams_gate_fail
    _teams_gate_env=$(command -v env 2>/dev/null) || teams_gate_fail
    _teams_gate_seen=
    for _teams_gate_name in meridian-web qwdtt-web; do
        _teams_gate_path="$_teams_gate_bin/$_teams_gate_name"
        if [ -L "$_teams_gate_path" ]; then
            teams_gate_owned "$_teams_gate_path" l || teams_gate_fail
            _teams_gate_target=$(readlink "$_teams_gate_path" 2>/dev/null) || teams_gate_fail
            case "$_teams_gate_name:$_teams_gate_target" in
                meridian-web:qwdtt-web|meridian-web:"$_teams_gate_bin/qwdtt-web"|qwdtt-web:meridian-web|qwdtt-web:"$_teams_gate_bin/meridian-web") ;;
                *) teams_gate_fail ;;
            esac
            continue
        fi
        [ -e "$_teams_gate_path" ] || continue
        [ -f "$_teams_gate_path" ] && [ -x "$_teams_gate_path" ] && teams_gate_owned "$_teams_gate_path" - || teams_gate_fail
        exec 9<"$_teams_gate_path" || teams_gate_fail
        [ -r /proc/self/fd/9 ] || teams_gate_fail
        _teams_gate_digest=$(sha256sum /proc/self/fd/9 2>/dev/null | awk '{print $1}') || teams_gate_fail
        case "$_teams_gate_digest" in ''|*[!0-9a-f]*) teams_gate_fail ;; esac
        [ "${#_teams_gate_digest}" -eq 64 ] || teams_gate_fail
        case "$_teams_gate_platform:$_teams_gate_digest" in
            entware:c610da0b02a26a390f3ad07f92fa3863bd38df515e48ae58aa8922ef7a451dde) : ;;
            entware:1bdd31499dd42745b83f9ecee7cf0f973b5f62bfa16e43d9ac66565866e1e5ab) : ;;
            entware:7ea9a1d7b7c9542e225da18c0d82e967d48b382a8f2b1706965ade7699985b5e) : ;;
            entware:0a5be4ba022ea4d3130861beaa45d0c1e97785adc5818479e689118ac4ce03be) : ;;
            entware:8d4c89770e21c66b87a8f9e61e029e7a8ae8e4ee25322f4074bdd2a16e3eb101) : ;;
            entware:b21216d4e18e790a2daa1e5e4a69171236bdf6ee72bdf5c227f89e95172bcd57) : ;;
            entware:ca3ad4db3dda6527f251dce59fcbe2764c8fef6512dc1dc81e25f2ccfb1f3ad1) : ;;
            entware:723699361e72037c7148316541054406760fdc2588ef40dc93ce906cb4e4575c) : ;;
            entware:f2f41c9e63f37b599bf74a93a5d06c54ca255ecadb7d2a7131c90afeb5e104bd) : ;;
            entware:c2fd95f5ce23777de65734e817dfa40dc57ae6f95254ad667955cd6f53b75bca) : ;;
            entware:8bb9f3b588a6661840b6c69650c2755a63796b1491e2ba910b5b64d875b1cc34) : ;;
            entware:2900dc7fc30cf524c6a0741c87af1ba46639a78cf623cc2a4cdabb65821ab2a0) : ;;
            entware:c3aa71b2207a6e84cb74367cff22d0379a9f5311873f1c103c8eeea95f6e7815) : ;;
            entware:600e7505eea45a864044b9c546d43cea7c58b49c352208e953d019f8ec956fe7) : ;;
            openwrt:24cc4771d5079122c29f1175e269ad575f671e2ff5948ecc84287027351b62b1) : ;;
            openwrt:5cd1a4aad1895df7216030b5fe07ea3f092cfc77fcb6e363b4b9e5f32251a87e) : ;;
            openwrt:023ffbb895d435416c5d9c1bd74241e0bc0cc023e5d7dd3d6d9f30750997d8c7) : ;;
            openwrt:dd28ad832b0742d8612458d6b0d6a3d64ee13543d7d7cf3bac3aae0eb3550e1f) : ;;
            openwrt:96773fd2c7eb6f8520a57e5b0491afda7327b881ab3b584dbfdc14e963ff9316) : ;;
            openwrt:905f546e46baaee6c2f69e50633e076be79e44ff2414bc0baa88a174f7fbb3f4) : ;;
            openwrt:ba9113e6993335283c5f30bb12cbbdc40598654cbeed8040bdf3d0f405fd7c9b) : ;;
            *) teams_gate_fail ;;
        esac
        [ -z "$_teams_gate_seen" ] || [ "$_teams_gate_seen" = "$_teams_gate_digest" ] || teams_gate_fail
        _teams_gate_seen=$_teams_gate_digest
    done
    [ -n "$_teams_gate_seen" ] || teams_gate_fail
    # This is a conservative pre-start check, not a hard cap on later peaks.
    _teams_gate_avail=$(awk '$1=="MemAvailable:" && $3=="kB" {if (seen++) exit 1; v=$2} END {if (seen==1) print v}' /proc/meminfo 2>/dev/null) || teams_gate_fail
    case "$_teams_gate_avail" in ''|*[!0-9]*) teams_gate_fail ;; esac
    [ "$_teams_gate_avail" -ge 49152 ] 2>/dev/null || teams_gate_fail
    # The validated inode is held on fd 9. Use the same inode, with a clean
    # environment, and return the actual panel transaction's exit status.
    exec "$_teams_gate_env" -i PATH="$PATH" /proc/self/fd/9 --direct-kit-teams-install
    teams_gate_fail
)

# Keep the traditional no-argument installer path. An explicit provider-only
# request is handled before the generic installer can mutate anything.
if [ -z "${QWDTT_INSTALL_SOURCE_ONLY:-}" ]; then
    for _teams_gate_arg do
        case "$_teams_gate_arg" in
            --teams-only)
                [ "$#" -eq 1 ] || { echo 'UNAVAILABLE' >&2; exit 1; }
                teams_one_slot_gate
                exit "$?" ;;
            --teams-only*) echo 'UNAVAILABLE' >&2; exit 1 ;;
        esac
    done
    # 5.91 (Этап 2 — установка под БС): поддержка --offline [папка|архив.tar.gz] и --mirror <URL>.
    [ -n "${MERIDIAN_OFFLINE:-}" ] && [ -z "${QWDTT_OFFLINE:-}" ] && QWDTT_OFFLINE="$MERIDIAN_OFFLINE"
    [ -n "${MERIDIAN_MIRROR_URL:-}" ] && [ -z "${QWDTT_MIRROR_URL:-}" ] && QWDTT_MIRROR_URL="$MERIDIAN_MIRROR_URL"
    [ -n "${MERIDIAN_CHANNEL+SET}" ] && [ -z "${QWDTT_CHANNEL+SET}" ] && QWDTT_CHANNEL="$MERIDIAN_CHANNEL"
    _m_next=""
    for _m_arg do
        if [ "$_m_next" = "offline" ]; then
            QWDTT_OFFLINE="$_m_arg"; _m_next=""; continue
        elif [ "$_m_next" = "mirror" ]; then
            QWDTT_MIRROR_URL="$_m_arg"; _m_next=""; continue
        fi
        case "$_m_arg" in
            --offline) QWDTT_OFFLINE="auto"; _m_next="offline" ;;
            --offline=*) QWDTT_OFFLINE="${_m_arg#--offline=}" ;;
            --mirror) _m_next="mirror" ;;
            --mirror=*) QWDTT_MIRROR_URL="${_m_arg#--mirror=}" ;;
        esac
    done
    if [ -n "${QWDTT_OFFLINE:-}" ] && [ -z "${QWDTT_OFFLINE_DIR:-}" ]; then
        if [ "$QWDTT_OFFLINE" = "auto" ]; then
            _m_self_dir=$(dirname "$0" 2>/dev/null || echo ".")
            if [ -f "$_m_self_dir/SHA256SUMS" ]; then
                QWDTT_OFFLINE_DIR="$_m_self_dir"
            elif [ -f "./SHA256SUMS" ]; then
                QWDTT_OFFLINE_DIR="$(pwd)"
            else
                for _m_cand in /tmp/mnt/*/meridian-offline* /tmp/meridian-offline*; do
                    if [ -d "$_m_cand" ] && [ -f "$_m_cand/SHA256SUMS" ]; then
                        QWDTT_OFFLINE_DIR="$_m_cand"; break
                    elif [ -f "$_m_cand" ]; then
                        QWDTT_OFFLINE="$_m_cand"; break
                    fi
                done
            fi
        fi
        if [ -z "${QWDTT_OFFLINE_DIR:-}" ] && [ -d "$QWDTT_OFFLINE" ]; then
            QWDTT_OFFLINE_DIR="$QWDTT_OFFLINE"
        elif [ -z "${QWDTT_OFFLINE_DIR:-}" ] && [ -f "$QWDTT_OFFLINE" ]; then
            _m_ext="/tmp/qwdtt-offline-$$"
            rm -rf "$_m_ext" 2>/dev/null || true
            mkdir -p "$_m_ext"
            case "$QWDTT_OFFLINE" in
                *.tar.gz|*.tgz) tar -xzf "$QWDTT_OFFLINE" -C "$_m_ext" ;;
                *.tar) tar -xf "$QWDTT_OFFLINE" -C "$_m_ext" ;;
                *) echo "Неизвестный формат офлайн-комплекта: $QWDTT_OFFLINE" >&2; exit 1 ;;
            esac
            if [ -f "$_m_ext/SHA256SUMS" ]; then
                QWDTT_OFFLINE_DIR="$_m_ext"
            else
                _m_sub=$(find "$_m_ext" -maxdepth 2 -name SHA256SUMS 2>/dev/null | head -n 1)
                if [ -n "$_m_sub" ]; then
                    QWDTT_OFFLINE_DIR=$(dirname "$_m_sub")
                else
                    echo "В офлайн-архиве $QWDTT_OFFLINE не найден SHA256SUMS" >&2; exit 1
                fi
            fi
        fi
        if [ -z "${QWDTT_OFFLINE_DIR:-}" ] || [ ! -f "$QWDTT_OFFLINE_DIR/SHA256SUMS" ]; then
            echo "Офлайн-комплект не найден (${QWDTT_OFFLINE:-auto}): нужна папка или .tar.gz с SHA256SUMS" >&2
            exit 1
        fi
        export QWDTT_OFFLINE_DIR
    fi
fi
# ============================================================
#  Meridian installer  —  Keenetic (Entware) + OpenWRT
#  Автоопределение архитектуры, установка, init.d автозапуск.
# ============================================================
#
# ┌──────────────────────────────────────────────────────────────────────────┐
# │  ПАРАМЕТРЫ ПОДКЛЮЧЕНИЯ — ВПИСЫВАЮТСЯ ЗДЕСЬ                               │
# └──────────────────────────────────────────────────────────────────────────┘
#
# Заполнил эти три строки — установка проходит ОДНОЙ КОМАНДОЙ и НЕ задаёт ни
# одного вопроса. Оставил пустыми — установщик спросит пароль и хеши, как
# спрашивал всегда (это и есть раздаваемый вид: в парковой копии строки пусты).
#
# Пир вписывать не нужно: он у нас один и стоит умолчанием ниже. Строка
# VSHITO_PEER существует для того дня, когда адрес сменится, — тогда правится
# одно место, а не память человека.
#
# ЧЕГО ЗДЕСЬ БЫТЬ НЕ ДОЛЖНО. Заполненный пароль превращает файл в СЕКРЕТ:
# кому дали файл — тому дали доступ. Поэтому заполненная копия НЕ КЛАДЁТСЯ В
# РАЗДАЧУ и не рассылается — она делается под один роутер и отдаётся его
# хозяину. В /var/www/qwdtt-bin/install.sh эти строки обязаны быть пустыми, и
# это проверяется прогоном (test-install.sh, раздел 19).
#
# Приоритет, от сильного к слабому:
#   1) переменная окружения  (PASSWORD=... sh install.sh)  — для наших прогонов;
#   2) вписанное здесь;
#   3) вопрос человеку.
# Так сделано намеренно: прогон обязан уметь подменить ЛЮБОЕ значение, не
# правя файл (правило 20 — иначе проверка ходит в боевое), а человек, вписавший
# строку, не обязан помнить про окружение.

VSHITO_PEER=""
VSHITO_PASSWORD=""
VSHITO_VK_HASHES=""

# ============================================================
#  ИСТОЧНИКИ БИНАРЕЙ (пробуются по порядку, до первого успешного).
#
#  Первым идёт ВНУТРЕННИЙ адрес шлюза — раздача по самому туннелю. Это
#  нужно там, где мобильный интернет режется по белому списку: туннель живёт
#  (он идёт через VK-релей), а скачивание с публичного адреса VPS уходит мимо
#  туннеля, туда, где закрыто. Добавить публичный адрес в список обхода нельзя:
#  как появится прямой TCP-путь клиент↔VPS, это станет петлёй.
#
#  Внутренний адрес один: 10.77.77.1 — шлюз RAW-режима. Второй, 10.66.66.1
#  (WG), СНЯТ 13.09.2026 вместе с самим модулем WireGuard — держать источник
#  для несуществующего шлюза значило бы ждать таймаут на каждой установке,
#  где такого шлюза уже физически нет (см. test-install.sh, «=== 16.
#  источника WG нет ни на одном адресе /16 ===», инвариант перевёрнут той же
#  датой). Берём только те источники, чья подсеть реально есть на
#  интерфейсах: иначе при установке с нуля, когда туннеля ещё нет, каждая
#  попытка висела бы до таймаута. Публичный адрес всегда последний — он же и
#  единственный при установке на чистый роутер.
# QWDTT_PUBLIC_BASE_URL — ТОЛЬКО для прогонов. Без этой возможности проверка
# установщика ходила бы в БОЕВУЮ раздачу и проверяла бы её, а не себя
# (правило 20 в CLAUDE.md — на этом уже сгорели тесты панели).
# Через `-`, а не `:-`: ЯВНО заданное пустое значение означает «публичного
# источника нет», а не «возьми боевой по умолчанию». Разница не теоретическая:
# с `:-` прогон с пустым адресом молча уходил в БОЕВУЮ раздачу и «успешно»
# ставил боевые файлы — то есть проверял не установщик, а её.
# QWDTT_CHANNEL — ОДНА переменная, ОДИН путь раздачи для ВСЕХ источников
# сразу (правило/инвариант 36: путь раздачи — одна функция на все источники,
# не три раздельных). 22.09.2026, живой случай: тестировщик с QWDTT_CHANNEL=
# beta получил боевой клиент и движок — внутренний источник шлюза
# (10.77.77.1:8080) был зашит константой «/bin» прямо в build_base_urls() и
# ни один канал его не трогал, пока PUBLIC_BASE_URL/PUBLIC_BASE_URL_RU кто-то
# (вызывающий скрипт, вручную) подменял на /beta по отдельности — то есть
# ТРИ источника решались ТРЕМЯ разными путями, и один остался забыт молча.
# Теперь канал ОДИН, читается ЗДЕСЬ, и от него зависят все источники по
# умолчанию разом — новый источник добавится к этому же правилу, а не заведёт
# четвёртое место для той же развилки.
QWDTT_CHANNEL="${QWDTT_CHANNEL:-bin}"
case "$QWDTT_CHANNEL" in
	bin|beta) ;;
	*) echo "ОТКАЗ: MERIDIAN_CHANNEL='$QWDTT_CHANNEL' неизвестен. Можно: bin, beta" >&2; exit 1 ;;
esac
# ЭКСПОРТ — ОБЯЗАТЕЛЕН. 22.09.2026, живой случай (тестировщик 2): install.sh
# ЗНАЛ QWDTT_CHANNEL=beta, а ustanovka-dns.sh (вызывается ниже, ОТДЕЛЬНЫМ
# процессом через `sh "$DNS_INSTALLER"`) канал не получал вовсе — обычная
# shell-переменная не переживает границу процесса, только ЭКСПОРТИРОВАННАЯ.
# Шаг DNS беты молча ставил ПРОД (meridian-dns 0.16 вместо 0.35 из беты).
MERIDIAN_CHANNEL="$QWDTT_CHANNEL"; export QWDTT_CHANNEL MERIDIAN_CHANNEL

PUBLIC_BASE_URL="${QWDTT_PUBLIC_BASE_URL-http://138.124.78.252:8080/$QWDTT_CHANNEL}"

# QWDTT_PUBLIC_BASE_URL_RU -- ВТОРОЙ публичный источник, 15.09.2026: у части
# клиентов из РФ режется путь до dl.meridianvpn.org (Cloudflare) на самой
# СТАРТОВОЙ команде (см. bot.py) -- ту команду отсюда не починить, install.sh
# к тому моменту ещё не скачан. Но у основного адреса ВЫШЕ (прямой IP, порт
# 8080, БЕЗ Cloudflare) тот же класс риска остаётся на случай, если резать
# станут не только облако Cloudflare, но и сам этот IP. Второй источник --
# сервер физически в РФ, обычный HTTP, без TLS вовсе (см. комментарий в
# /root/sync-ru-mirror.sh -- секретности тут защищать нечего, сумму каждого
# файла install.sh и так сверяет сам).
#
# У RU-зеркала БЕТЫ ПОКА НЕТ (см. /root/sync-ru-mirror.sh) — при
# QWDTT_CHANNEL=beta этот источник просто ОТКЛЮЧЁН по умолчанию (пусто), а не
# молча указывает на боевой /bin: подставить чужой канал тайком хуже, чем не
# подставить источник вовсе (правило 39 — пустой список честнее ложного).
if [ "$QWDTT_CHANNEL" = beta ]; then
	PUBLIC_BASE_URL_RU="${QWDTT_PUBLIC_BASE_URL_RU-}"
else
	# ПУСТОЕ ЗНАЧЕНИЕ = ОТКЛЮЧЕНО, тем же приёмом через `-`, что и выше: прогон
	# теста способен явно обнулить оба публичных источника и не уйти в боевые.
	PUBLIC_BASE_URL_RU="${QWDTT_PUBLIC_BASE_URL_RU-http://45.10.247.23/$QWDTT_CHANNEL}"
fi

have_local_net() {
	# $1 — префикс адреса, например "10.77.77."
	if command -v ip >/dev/null 2>&1; then
		ip -4 addr show 2>/dev/null | grep -q "inet $1"
	elif command -v ifconfig >/dev/null 2>&1; then
		ifconfig 2>/dev/null | grep -q "addr:$1\|inet $1"
	else
		return 1
	fi
}

# local_ipv4 — все наши IPv4, по одному в строке.
local_ipv4() {
	if command -v ip >/dev/null 2>&1; then
		ip -4 addr show 2>/dev/null | awk '$1 == "inet" { split($2, a, "/"); print a[1] }'
		return 0
	fi
	if command -v ifconfig >/dev/null 2>&1; then
		ifconfig 2>/dev/null | sed -n 's/.*addr:\([0-9][0-9.]*\).*/\1/p'
		ifconfig 2>/dev/null | sed -n 's/.*inet \([0-9][0-9.]*\).*/\1/p'
		return 0
	fi
	return 1
}

# same_net16 — есть ли у нас адрес в ОДНОЙ /16 с указанным шлюзом.
#
# ПОЧЕМУ НЕ ПРЕФИКС СТРОКОЙ, как было до 31.08.2026. Прежняя проверка строила
# префикс отбрасыванием последнего октета — то есть всегда /24: у шлюза
# 10.66.66.1 получалось «10.66.66.», и роутер с адресом 10.66.0.5 совпадения не
# давал. Подсеть WG расширена 25.08 до 10.66.0.0/16, новые роутеры получают
# 10.66.0.x — и внутренний источник обновлений МОЛЧА выпадал из списка,
# оставляя только публичный адрес. Молча — потому что установка при этом
# проходит; заметно стало бы лишь там, где публичный путь недоступен, а у
# клиентов за CGNAT это ровно тот случай, где внутренний источник единственный.
#
# Адрес самого шлюза НЕ менялся: 10.66.66.1 и 10.77.77.1 прежние. Здесь правится
# только проверка «мой ли это адрес», а не список источников.
#
# Сравниваются ЧИСЛА октетов, а не начало строки: строковое сравнение молча
# перестаёт значить задуманное при любой смене маски, а число — нет.
same_net16() {
	_addrs=$(local_ipv4) || return 1
	[ -n "$_addrs" ] || return 1
	echo "$_addrs" | awk -v gw="$1" '
		BEGIN { split(gw, g, ".") }
		{ split($1, o, "."); if (o[1] == g[1] && o[2] == g[2]) { found = 1 } }
		END { exit found ? 0 : 1 }'
}

build_base_urls() {
	# Явные if вместо «check && urls=...»: под set -e список A && B со
	# сработавшим «нет» имеет статус 1 и уронил бы подстановку команды.
	#
	# Склейка через ${_urls:+$_urls } — чтобы не было ни ведущего пробела, ни
	# пустых элементов. Раньше при пустом $_urls список начинался с пробела, и
	# строка «Источники обновлений:  http://…» с двумя пробелами читалась как
	# «первый источник пустой». Сам цикл `for base in $BASE_URLS` пустые поля
	# отбрасывает, то есть беды от этого не было, — но диагноз по такому выводу
	# ставится неверный, а это стоит времени в аварии (18.08.2026 стоило).
	_urls=""
	# QWDTT_INTERNAL_BASES — ТОЛЬКО для прогонов: список внутренних адресов шлюза
	# видом «10.77.77.1 10.66.66.1». Пустое значение означает «внутренних
	# источников нет». Без этой возможности проверка установщика ходила бы в
	# БОЕВОЙ шлюз: он живёт на той же машине, где гоняются проверки, и его
	# подсеть на ней есть — то есть тест проверял бы боевую раздачу вместо себя
	# (правило 20, уже стоило нам зелёных тестов панели).
	# WG (10.66.66.1) СНЯТ 13.09.2026 вместе с самим модулем — умолчание
	# держит только живой шлюз RAW-режима.
	if [ -n "${QWDTT_OFFLINE_DIR:-}" ]; then
		echo "local://${QWDTT_OFFLINE_DIR%/}"
		return 0
	fi
	for _ip in ${QWDTT_INTERNAL_BASES-10.77.77.1 10.78.77.1}; do
		if same_net16 "$_ip"; then
			# ТОТ ЖЕ $QWDTT_CHANNEL, что и у публичных источников выше — не
			# отдельная константа «/bin». Это и есть правка 22.09.2026.
			_urls="${_urls:+$_urls }http://$_ip:8080/$QWDTT_CHANNEL"
		fi
	done
	[ -n "${QWDTT_MIRROR_URL:-}" ] && _urls="${_urls:+$_urls }${QWDTT_MIRROR_URL%/}"
	[ -n "$PUBLIC_BASE_URL_RU" ] && _urls="${_urls:+$_urls }$PUBLIC_BASE_URL_RU"
	[ -n "$PUBLIC_BASE_URL_GH" ] && _urls="${_urls:+$_urls }$PUBLIC_BASE_URL_GH"
	_urls="${_urls:+$_urls }$PUBLIC_BASE_URL"
	echo "$_urls"
}

# base_urls_sane — в списке источников нет пустых элементов и он не пуст.
# Отдельной функцией, чтобы это проверял и прогон, и публикация: пустой источник
# обязан быть заметной ошибкой при выкате, а не тихим первым элементом.
base_urls_sane() {
	_list="${1:-$BASE_URLS}"
	case "$_list" in
		"" ) echo "список источников пуст"; return 1 ;;
		" "*|*"  "*|*" " ) echo "в списке источников пустой элемент: «$_list»"; return 1 ;;
	esac
	for _u in $_list; do
		case "$_u" in
			http://*|https://*|local://*) : ;;
			*) echo "источник не похож на адрес: «$_u»"; return 1 ;;
		esac
	done
	return 0
}

# BASE_URLS СОБИРАЕТСЯ НИЖЕ, ПОСЛЕ detect_platform — не здесь. GitHub-адрес
# (PUBLIC_BASE_URL_GH) зависит от ветки entware/openwrt, а на этом месте
# файла $PLATFORM ещё не определён. Между этой строкой и первым реальным
# использованием $DL/BASE_URLS (pick_downloader, внутри check_env в самом
# низу файла) ничего их не трогает — перенос безопасен, проверено просмотром
# всех мест вызова 15.09.2026.
# ============================================================

set -e

# Пути. Переменные QWDTT_* — ТОЛЬКО для прогонов: установку нельзя проверять
# установкой на живой роутер, а не проверять её — это ровно то, чем обернулась
# авария 18.08.2026 (новый клиент не смог поставиться дважды подряд).
# ---------- ПЛАТФОРМА: Entware или нативный OpenWrt ----------
#
# ДВЕ РАЗНЫЕ СИСТЕМЫ, А НЕ ОДНА С ОГОВОРКАМИ. На Keenetic всё живёт в /opt —
# это каталог Entware, добавленный поверх прошивки. На нативном OpenWrt /opt
# нет вовсе: бинари идут в /usr/sbin, настройки в /etc, автозапуск — procd в
# /etc/init.d. Один и тот же файл install.sh обслуживает обе, и путать их
# нельзя: установка «как на Keenetic» на OpenWrt кладёт файлы туда, где их
# никто не ищет, и роутер выглядит установленным, не будучи им.
#
# КАК РАЗЛИЧАЕМ. По наличию Entware, а не по наличию procd: procd есть и на
# тех Keenetic, где рядом стоит Entware, а /opt/etc/init.d — признак именно
# Entware. Порядок проверки поэтому такой: сначала Entware, потом OpenWrt.
#
# QWDTT_PLATFORM — крючок для стенда: воспроизвести нативный OpenWrt на машине
# сборки иначе нечем, а ошибка в путях видна только на живом роутере.
detect_platform() {
	if [ -n "${QWDTT_PLATFORM:-}" ]; then
		PLATFORM="$QWDTT_PLATFORM"
		return 0
	fi
	if [ -d /opt/etc/init.d ] || [ -d /opt/bin ]; then
		PLATFORM="entware"
		return 0
	fi
	if [ -d /etc/init.d ] && { [ -f /etc/rc.common ] || [ -x /sbin/procd ] || [ -x /usr/sbin/procd ]; }; then
		PLATFORM="openwrt"
		return 0
	fi
	# Ни того, ни другого — это НЕ «наверное Entware». Молча выбрать платформу
	# значит разложить файлы наугад; отказ здесь дешевле половинной установки.
	PLATFORM=""
	return 1
}

detect_platform || true

# ВЕТКА GITHUB ПО ПЛАТФОРМЕ — entware/openwrt используют РАЗНЫЕ бинарники
# (qwdtt-web-arm64 против qwdtt-web-arm64-openwrt и т.д.), поэтому ветка
# выбирается здесь, сразу после того как $PLATFORM стал известен, и ПЕРЕД
# первым построением BASE_URLS. Пустая строка (QWDTT_PUBLIC_BASE_URL_GH="")
# отключает источник — тем же приёмом через `-`, что и у остальных
# PUBLIC_BASE_URL* переменных: прогон способен явно обнулить его.
GH_BRANCH="entware"
[ "${PLATFORM:-}" = "openwrt" ] && GH_BRANCH="openwrt"
# GITHUB — ТОЛЬКО ДЛЯ КАНАЛА bin. 22.09.2026, живой случай (тестировщик 2):
# ветка на GitHub всегда ПРОД (entware/openwrt, не завязана на QWDTT_CHANNEL
# вовсе) — раздачи под бету там нет и не заводили. При QWDTT_CHANNEL=beta
# источник молча предлагал прод-файлы вперемешку с честной бетой из
# остальных источников. Тем же приёмом, что уже применён к RU-зеркалу
# (PUBLIC_BASE_URL_RU выше): при beta источник просто ОТКЛЮЧЁН.
if [ "$QWDTT_CHANNEL" = beta ]; then
	PUBLIC_BASE_URL_GH="${QWDTT_PUBLIC_BASE_URL_GH-}"
else
	PUBLIC_BASE_URL_GH="${QWDTT_PUBLIC_BASE_URL_GH-https://raw.githubusercontent.com/JinComputers/meridian-router/$GH_BRANCH}"
fi
BASE_URLS=$(build_base_urls)
BASE_URLS_VSE="$BASE_URLS"

if [ "${PLATFORM:-}" = "openwrt" ]; then
	# НАТИВНЫЙ OpenWrt. Пути замерены по shag2/shag3, которыми мы ставили
	# вручную весь сентябрь, а не взяты по аналогии с Entware.
	INSTALL_DIR="${QWDTT_INSTALL_DIR:-/usr/sbin}"
	CONF_DIR="${QWDTT_CONF_DIR:-/etc/qwdtt}"
	# Лога-файла у клиента здесь НЕТ: под procd он пишет в logd, и файл не
	# появится никогда. Путь всё равно задан — его ждут mkdir и уборка, — но
	# смотреть журнал надо через logread.
	LOG_FILE="${QWDTT_LOG_FILE:-/var/log/qwdtt.log}"
	RUN_DIR="${QWDTT_RUN_DIR:-/tmp/qwdtt-run}"
	# Копии прежних версий — в /etc/qwdtt/backup, а не в /opt/var/backup:
	# второго раздела здесь нет, и всё наше должно лежать в одном месте.
	BACKUP_DIR="${QWDTT_BACKUP_DIR:-/etc/qwdtt/backup}"
else
	INSTALL_DIR="${QWDTT_INSTALL_DIR:-/opt/bin}"
	CONF_DIR="${QWDTT_CONF_DIR:-/opt/etc/qwdtt}"
	LOG_FILE="${QWDTT_LOG_FILE:-/opt/var/log/qwdtt.log}"
	RUN_DIR="${QWDTT_RUN_DIR:-/tmp/qwdtt-run}"
	BACKUP_DIR="${QWDTT_BACKUP_DIR:-/opt/var/backup/qwdtt}"
fi
# Определяем до создания файлов: переустановка никогда не изменяет маршруты.
# До создания .hero-seed-pending и журнала. Этот предварительный осмотр
# не берёт блокировку панели и сам не запускает клиент либо восстановление.
meridian_standard_install_ok() (
	_mg_bin=${INSTALL_DIR%/}
	_mg_conf=${CONF_DIR%/}
	_mg_alt=$_mg_conf
	case "$_mg_conf" in
		*/qwdtt) _mg_alt=${_mg_conf%/*}/meridian ;;
		*/meridian) _mg_alt=${_mg_conf%/*}/qwdtt ;;
	esac
	# Считаем занятым и незавершённый журнал без installed. В частности,
	# возможны pending, held, старые поколения и битые ссылки.
	_mg_free() { [ ! -e "$1" ] && [ ! -L "$1" ]; }
	case "${PLATFORM:-}" in
		entware)
			_mg_life=${_mg_bin%/*}/meridian
			_mg_free "$_mg_life/.qwdtt-ota-transition" || exit 1 ;;
		openwrt)
			_mg_free "${_mg_bin%/*}/lib/meridian-ota/.in-progress" || exit 1 ;;
		*) exit 0 ;; # Диагностика неопределённой платформы остаётся в check_env.
	esac
	for _mg_dir in "$_mg_conf" "$_mg_alt"; do
		# Только чтение. Не подключать конфиг как shell-код. Поддерживаем оба
		# исторических имени каталога и файла, включая штатные симлинки.
		for _mg_cfg in "$_mg_dir/qwdtt.conf" "$_mg_dir/meridian.conf"; do
			_mg_free "$_mg_cfg" && continue
			[ -f "$_mg_cfg" ] && [ -r "$_mg_cfg" ] || exit 1
		done
	done
	# Ссылка на временный каталог незавершённого OTA блокирует замену.
	for _mg_file in qwdtt meridian meridian-ctl qwdtt-ctl meridian-run qwdtt-run; do
		[ -L "$_mg_bin/$_mg_file" ] || continue
		_mg_link=$(readlink "$_mg_bin/$_mg_file" 2>/dev/null) || exit 1
		case "/$_mg_link" in */meridian-ota/*|*/.meridian-entware-*/?*) exit 1 ;; esac
	done
	exit 0
)
if [ -z "${QWDTT_INSTALL_SOURCE_ONLY:-}" ] && ! meridian_standard_install_ok; then
	echo "[meridian] Установка остановлена: выполняется фоновое обновление или недоступны файлы настроек. Повторите попытку через минуту." >&2
	exit 1
fi


HERO_SEED_FRESH=1
for _hf in "$CONF_DIR/qwdtt.conf" "$CONF_DIR/meridian.conf" "$CONF_DIR/meridian-dns.yaml" "$CONF_DIR/meridian-gruppy.json" "$CONF_DIR/.spisok-po-umolchaniyu" "$CONF_DIR/.telegram-po-umolchaniyu" "$CONF_DIR/meridian-mode.state"; do
    [ ! -e "$_hf" ] || HERO_SEED_FRESH=0
done
if [ "${PLATFORM:-}" = openwrt ]; then
 for _hd in /etc/meridian /etc/qwdtt; do
  for _hn in meridian.conf qwdtt.conf meridian-dns.yaml meridian-gruppy.json meridian-route.list; do [ ! -e "$_hd/$_hn" ] || HERO_SEED_FRESH=0; done
 done
else
 for _hd in /opt/etc/meridian /opt/etc/qwdtt; do
  for _hn in meridian.conf qwdtt.conf meridian-dns.yaml meridian-gruppy.json meridian-route.list; do [ ! -e "$_hd/$_hn" ] || HERO_SEED_FRESH=0; done
 done
fi
[ ! -e "$CONF_DIR/meridian-route.list" ] || HERO_SEED_FRESH=0
[ -z "${QWDTT_DNS_CONF:-}" ] || [ ! -e "$QWDTT_DNS_CONF" ] || HERO_SEED_FRESH=0
# Маркер начатой чистой установки переживает разрыв сессии до заполнения списка.
if [ -e "$CONF_DIR/.hero-seed-pending" ]; then HERO_SEED_FRESH=0; HERO_SEED_INTERRUPTED=1
elif [ "$HERO_SEED_FRESH" = 1 ] && [ -z "${QWDTT_INSTALL_SOURCE_ONLY:-}" ]; then
 mkdir -p "$CONF_DIR" && : > "$CONF_DIR/.hero-seed-pending" || HERO_SEED_FRESH=0
fi
CONF_FILE="$CONF_DIR/qwdtt.conf"
DEVICE_ID_FILE="$CONF_DIR/.device_id"
HW_ID_FILE="$CONF_DIR/.hw_id"
BIN_PATH="$INSTALL_DIR/qwdtt"
INITD_ENTWARE_DIR="${QWDTT_INITD_ENTWARE_DIR:-/opt/etc/init.d}"
# Каталог автозапусков OpenWrt — ПЕРЕМЕННОЙ по той же причине, что и всё
# остальное: стенд обязан писать в поддельное дерево, а не в настоящий /etc.
# Проверка «файл лёг куда надо» без этого превратилась бы в запись на машине
# сборки — то есть проверяла бы её, а не установщик (правило 20).
INITD_OPENWRT_DIR="${QWDTT_INITD_OPENWRT_DIR:-/etc/init.d}"
HOTPLUG_OPENWRT_DIR="${QWDTT_HOTPLUG_OPENWRT_DIR:-/etc/hotplug.d/iface}"  # 18.10.2026: хук слоя DNS-через-туннель (ifup туннеля → out ensure)
RCD_OPENWRT_DIR="${QWDTT_RCD_OPENWRT_DIR:-/etc/rc.d}"

# ЖУРНАЛ УСТАНОВКИ — полный вывод; на экран идёт короткий (владелец 02.10.2026: «вывод строчек установщика сократить,
# оставить диагностику для нас»). QWDTT_VERBOSE=1 — как раньше, всё на экран.
if [ -z "${QWDTT_INSTALL_LOG:-}" ]; then
	if [ -d /opt/var/log ]; then QWDTT_INSTALL_LOG=/opt/var/log/meridian-install.log; else QWDTT_INSTALL_LOG=/tmp/meridian-install.log; fi
fi
: > "$QWDTT_INSTALL_LOG" 2>/dev/null || QWDTT_INSTALL_LOG=/dev/null
# zhurnal_na_flesh — 17.10.2026 (клиент 2): на чистом Entware /opt/var/log в начале установки ещё нет, журнал шёл в /tmp
# и пропадал при перезагрузке. В конце (и при обрыве по die) дописываем его в /opt/var/log/meridian-install.log.
zhurnal_na_flesh() {
	_zf_k="${QWDTT_INSTALL_LOG_FLESH:-/opt/var/log/meridian-install.log}"
	[ "$QWDTT_INSTALL_LOG" = /tmp/meridian-install.log ] || return 0
	[ -s "$QWDTT_INSTALL_LOG" ] && [ -d "$(dirname "$_zf_k")" ] || return 0
	cat "$QWDTT_INSTALL_LOG" >> "$_zf_k" 2>/dev/null || return 0
	rm -f "$QWDTT_INSTALL_LOG" 2>/dev/null
	QWDTT_INSTALL_LOG="$_zf_k"
	return 0
}
# vid — текст для человека: прежние внутренние имена → meridian. Константы протокола WDTT-WRAP-* (WDTT-WRAP-v1,
# WDTT-WRAP-ID-v1) не трогаются никогда. Схема wdtt:// с 17.10.2026 — обычное старое слово: в текстах для людей она
# становится meridian:// (приложения теперь принимают meridian://).
vid() { printf '%s\n' "$1" | sed -e 's/WDTT-WRAP/@@WW@@/g; s/qwdtt/meridian/g; s/QWDTT/MERIDIAN/g; s/Qwdtt/Meridian/g; s/wdtt/meridian/g; s/WDTT/MERIDIAN/g; s/@@WW@@/WDTT-WRAP/g'; }
vid_potok() { sed -e 's/WDTT-WRAP/@@WW@@/g; s/qwdtt/meridian/g; s/QWDTT/MERIDIAN/g; s/Qwdtt/Meridian/g; s/wdtt/meridian/g; s/WDTT/MERIDIAN/g; s/@@WW@@/WDTT-WRAP/g'; }
# ---------------------------------------------------------------------------------------------------------------------
# 24.10.2026 (владелец): КОНТРОЛЬ ВЫШЕСТОЯЩИХ DNS ПРОШИВКИ (Keenetic). У клиента 5a7581c1 после установки у DNS-прокси
# прошивки не осталось ни одного вышестоящего сервера — роутер не отвечал на имена (NXDOMAIN у всех сайтов), хотя
# интернет по адресам работал. Решение владельца: подключение «Meridian» создаём как и раньше, но (1) в журнал пишем число
# вышестоящих DNS на границе каждого этапа, чтобы увидеть, НА КАКОМ ШАГЕ они пропадают; (2) в конце проверяем и, если их
# нет, прописываем (прежние, запомненные в начале установки; иначе Яндекс 77.88.8.8/77.88.8.1) и сохраняем настройки прошивки.
# Только entware (ndmc). ndmc — с пустым LD_LIBRARY_PATH (с библиотеками Entware он падает). Ничего не делает, если ndmc нет.
DNSUP_FILE="${QWDTT_DNSUP_FILE:-/opt/etc/qwdtt/dns-upstream.before}"
dnsup_spisok() {
	[ "$PLATFORM" = "entware" ] || return 0
	command -v ndmc >/dev/null 2>&1 || return 0
	LD_LIBRARY_PATH= ndmc -c "show ip name-server" 2>/dev/null | grep -oE '([0-9]{1,3}\.){3}[0-9]{1,3}' | grep -vE '^(127\.|0\.0\.0\.0$)' | sort -u
}
dnsup_zamer() {
	[ "$PLATFORM" = "entware" ] || return 0
	command -v ndmc >/dev/null 2>&1 || return 0
	_du_l=$(dnsup_spisok | tr '\n' ' ')
	_du_n=$(printf '%s' "$_du_l" | wc -w | tr -d ' ')
	echo "[dns-upstream] $1: вышестоящих DNS прошивки: ${_du_n:-0} ${_du_l:+($_du_l)}" >> "$QWDTT_INSTALL_LOG" 2>/dev/null
	return 0
}
dnsup_zapomnit() {
	[ "$PLATFORM" = "entware" ] || return 0
	[ -s "$DNSUP_FILE" ] && return 0
	_du_l=$(dnsup_spisok)
	[ -n "$_du_l" ] || return 0
	mkdir -p "$(dirname "$DNSUP_FILE")" 2>/dev/null
	printf '%s\n' "$_du_l" > "$DNSUP_FILE.tmp" 2>/dev/null && mv -f "$DNSUP_FILE.tmp" "$DNSUP_FILE" 2>/dev/null
	return 0
}
dnsup_pochinit() {
	[ "$PLATFORM" = "entware" ] || return 0
	command -v ndmc >/dev/null 2>&1 || return 0
	LD_LIBRARY_PATH= ndmc -c "show version" 2>&1 | grep -q "release" || return 0   # ndmc не ответил — не гадаем
	[ -n "$(dnsup_spisok)" ] && return 0
	_du_s=""; [ -s "$DNSUP_FILE" ] && _du_s=$(cat "$DNSUP_FILE")
	[ -n "$_du_s" ] || _du_s="77.88.8.8 77.88.8.1"
	for _du_a in $_du_s; do LD_LIBRARY_PATH= ndmc -c "ip name-server $_du_a" >/dev/null 2>&1; done
	LD_LIBRARY_PATH= ndmc -c "system configuration save" >/dev/null 2>&1
	if [ -n "$(dnsup_spisok)" ]; then
		etap "У роутера не было вышестоящих DNS — прописал: $(printf '%s' "$_du_s" | tr '\n' ' ')"
	else
		say "ВНИМАНИЕ: у роутера нет вышестоящих DNS и прописать не удалось — выполните: ndmc -c \"ip name-server 77.88.8.8\"; ndmc -c \"system configuration save\""
	fi
	return 0
}
# say — подробность: всегда в журнал; на экран — при QWDTT_VERBOSE=1 или если это предупреждение/сбой.
POSLEDNIJ_SHAG=""
say() {
	_say_t=$(vid "$1")
	POSLEDNIJ_SHAG="$_say_t"
	case "$1" in
		*"Мало места"*|*"не вышло"*|*"Не скачать"*|*"не ELF"*|*"не совпала"*|*"Не подменить"*|*" пришло "*)
			_nl=$(printf '\n_'); _nl=${_nl%_}
			FAIL_WHY="${FAIL_WHY:+$FAIL_WHY$_nl}$_say_t" ;;
	esac
	echo "[meridian] $_say_t" >> "$QWDTT_INSTALL_LOG" 2>/dev/null
	case "${QWDTT_VERBOSE:-0}:$1" in
		1:*|0:*ВНИМАНИЕ*|0:*ОШИБКА*|0:*ОТКАЗ*|0:*"!!!"*|0:*"не встал"*|0:*"не скача"*|0:*"не удалось"*|0:*"не поставил"*|0:*"НАПИШИ"*) echo "[meridian] $_say_t" ;;
	esac
	return 0
}
# etap — название этапа: всегда на экран и в журнал.
etap() { _et=$(vid "$1"); POSLEDNIJ_SHAG="$_et"; echo "[meridian] $_et"; echo "[meridian] $_et" >> "$QWDTT_INSTALL_LOG" 2>/dev/null; dnsup_zamer "на этапе «$_et»"; return 0; }
# vecho — echo только при QWDTT_VERBOSE=1 (рамки и повторы).
vecho() { [ "${QWDTT_VERBOSE:-0}" = 1 ] && echo "$@"; return 0; }


# ---------- СОСТАВ НАТИВНОГО OpenWrt ----------
#
# ЧТО СТАВИТСЯ И КУДА (пути замерены по shag2/shag3, которыми мы ставили
# вручную весь сентябрь, а не выведены по аналогии с Entware):
#
#   /usr/sbin/meridian-run         запускатель клиента (procd не умеет stdin); /usr/sbin/qwdtt-run — ссылка на него для прежних init
#   /etc/init.d/qwdtt              автозапуск клиента
#   /etc/qwdtt/meridian.nft        таблица inet meridian: наборы и пометка
#   /etc/init.d/meridian-nft       загрузчик этой таблицы
#   /usr/sbin/meridian-mode        переключатель чёрного/белого режима
#   /usr/sbin/meridian-antidpi     анти-DPI (+ ctl, init, antidpi.nft), если есть модули ядра
#   /etc/init.d/meridian-lan       защита LAN от совпадения с апстримом
#   /etc/init.d/meridian-route-min движок маршрута по метке
#   /usr/sbin/meridian-route-hold  предохранитель
#   /usr/sbin/meridian-dns         сервер DNS (владелец модели доменов)
#   /etc/init.d/meridian-dns       его автозапуск
#
# ПОЧЕМУ ОТДЕЛЬНОЙ ФУНКЦИЕЙ, А НЕ ВНУТРИ ОБЩЕГО ПОТОКА: на Entware ничего из
# этого нет и быть не должно. Смешав, мы получили бы ветвления в каждом шаге и
# однажды поставили бы кусок OpenWrt на Keenetic.
# install_owrt_hotplug_out — хук подъёма туннеля для слоя «DNS роутера через туннель» (Кот 1, 18.10.2026): при ifup интерфейса
# meridian переставляет хост-маршруты на чистые резолверы (`meridian-mode out ensure`). НЕФАТАЛЬНО: нет файла в раздаче/каталога — слой
# работает и без него до первого пересоздания интерфейса, об этом сказано.
install_owrt_hotplug_out() {
	_hp="$HOTPLUG_OPENWRT_DIR/90-meridian-out"
	mkdir -p "$HOTPLUG_OPENWRT_DIR" 2>/dev/null || { say "  хук слоя DNS-через-туннель: нет каталога $HOTPLUG_OPENWRT_DIR — пропущен"; return 0; }
	note_created "$_hp"
	owrt_otlozhit "$_hp"
	if fetch_to_target "90-meridian-out.hotplug" "$_hp" 300 script; then
		chmod 755 "$_hp" 2>/dev/null || true
		say "  поставлен: $_hp"
	else
		say "  хук слоя DNS-через-туннель не скачался — слой включится, но после пересоздания туннеля сам не переставится (обновите скрипты позже)"
	fi
	return 0
}

# install_owrt_runner — запускатель клиента под именем meridian-run (5.70, 18.10.2026; прежнее имя qwdtt-run) и ссылка
# qwdtt-run -> meridian-run для init, поставленных раньше (они зовут /usr/sbin/qwdtt-run и должны жить после обновления).
# СИМВОЛИЧЕСКАЯ ССЫЛКА, а не копия и не жёсткая: файл на флеше один (8 КБ второй раз не занимаем), они не разойдутся при
# следующей замене (жёсткая ссылка рвётся заменой через mv и оставляет старое содержимое под старым именем); подмена —
# ln -s во временное имя и mv, окна «имени нет» нет; ссылка относительная (работает и в чужом корне). Нет ссылок — жёсткая,
# нет и её — копия (cp -p). Источник раздачи meridian-run; у зеркала, где его ещё нет, берём qwdtt-run (тот же файл).
install_owrt_runner() {
	_r_dst="$INSTALL_DIR/meridian-run"
	note_created "$_r_dst"
	owrt_otlozhit "$_r_dst"
	if ! fetch_to_target "meridian-run" "$_r_dst" 500 script; then
		say "  meridian-run в раздаче не нашёлся — беру тот же файл под прежним именем"
		fetch_to_target "qwdtt-run" "$_r_dst" 500 script || die "Не установить запускатель клиента в $_r_dst"
	fi
	chmod 755 "$_r_dst" 2>/dev/null || true
	say "  поставлен: $_r_dst"
	owrt_runner_link
	return 0
}

# owrt_runner_link — qwdtt-run -> meridian-run (см. выше). НЕФАТАЛЬНО: init этого выпуска зовёт meridian-run.
owrt_runner_link() {
	_r_dst="$INSTALL_DIR/meridian-run"; _r_old="$INSTALL_DIR/qwdtt-run"
	[ -f "$_r_dst" ] || return 0
	if [ -L "$_r_old" ] && [ "$(readlink "$_r_old" 2>/dev/null)" = "meridian-run" ]; then return 0; fi
	if [ ! -L "$_r_old" ]; then note_created "$_r_old"; owrt_otlozhit "$_r_old"; fi
	rm -f "$_r_old.new" 2>/dev/null
	if ln -s meridian-run "$_r_old.new" 2>/dev/null || ln "$_r_dst" "$_r_old.new" 2>/dev/null || cp -p "$_r_dst" "$_r_old.new" 2>/dev/null; then
		if mv -f "$_r_old.new" "$_r_old" 2>/dev/null; then
			say "  ссылка для прежних автозапусков: $_r_old -> meridian-run"
			return 0
		fi
	fi
	rm -f "$_r_old.new" 2>/dev/null
	say "  ссылка $_r_old не поставилась — автозапуск этого выпуска зовёт meridian-run и работает без неё"
	return 0
}

install_openwrt_part() { # install_openwrt_part <имя> <куда> <права> <вид: elf|script>
	_p_name="$1"; _p_dest="$2"; _p_mode="${3:-755}"; _p_kind="${4:-script}"
	note_created "$_p_dest"
	owrt_otlozhit "$_p_dest"
	# ВИД ФАЙЛА ПЕРЕДАЁТСЯ ЯВНО. fetch_to_target по умолчанию ждёт ELF, и
	# скрипт с шебангом она отвергает как «источник отдал не то» — отказ верный
	# по форме и бессмысленный по сути. Стенд поймал это на первом же прогоне:
	# клиент лёг, а qwdtt-run — нет, и причина в вызове, а не в файле.
	if ! fetch_to_target "$_p_name" "$_p_dest" 500 "$_p_kind"; then
		die "Не установить $_p_name в $_p_dest"
	fi
	chmod "$_p_mode" "$_p_dest" 2>/dev/null || true
	say "  поставлен: $_p_dest"
}

# enable_openwrt_service — включить автозапуск И ПРОВЕРИТЬ ФАКТ.
#
# `enable` у rc.common возвращает 0 и когда ссылка появилась, и когда нет
# (замер кота 1 в shag2). Поэтому смотрим на симлинк в /etc/rc.d, а не на код
# возврата: иначе «автозапуск настроен» окажется зелёным на роутере, где после
# перезагрузки ничего не поднимется.
enable_openwrt_service() { # enable_openwrt_service <имя>
	_e_name="$1"
	[ -x "$INITD_OPENWRT_DIR/$_e_name" ] || { say "  !!! нет $INITD_OPENWRT_DIR/$_e_name — включать нечего"; return 1; }
	# Прежние ссылки ЭТОЙ службы снимаем до enable (авария 30.09.2026: у клиента
	# остались и S99qwdtt от раннего init, и S95qwdtt от нового).
	"$INITD_OPENWRT_DIR/$_e_name" disable >/dev/null 2>&1 || true
	rm -f "$RCD_OPENWRT_DIR"/S[0-9][0-9]"$_e_name" "$RCD_OPENWRT_DIR"/K[0-9][0-9]"$_e_name" 2>/dev/null || true
	"$INITD_OPENWRT_DIR/$_e_name" enable >/dev/null 2>&1 || true
	if ls "$RCD_OPENWRT_DIR"/*"$_e_name" >/dev/null 2>&1; then
		say "  автозапуск включён: $_e_name"
		return 0
	fi
	# ИНИТ НЕ ПОД procd (meridian-lan, Кот 1 27.09.2026): enable молчит и
	# ссылку не ставит. Порядок старта назван в самом init строкой START= —
	# по нему ставим ссылку сами и говорим об этом прямо. Без START= не
	# угадываем: номер наугад хуже честного «не включился».
	_e_start=$(sed -n 's/^START=\([0-9][0-9]*\).*/\1/p' "$INITD_OPENWRT_DIR/$_e_name" 2>/dev/null | head -1)
	if [ -n "$_e_start" ]; then
		mkdir -p "$RCD_OPENWRT_DIR" 2>/dev/null || true
		ln -sf "../init.d/$_e_name" "$RCD_OPENWRT_DIR/S$_e_start$_e_name" 2>/dev/null || true
		if ls "$RCD_OPENWRT_DIR"/*"$_e_name" >/dev/null 2>&1; then
			say "  автозапуск включён: $_e_name (ссылка S$_e_start поставлена вручную — enable её не создал)"
			return 0
		fi
	fi
	say "  !!! автозапуск $_e_name НЕ включился — после перезагрузки служба не поднимется"
	say "      проверить: /etc/init.d/$_e_name enabled ; ls -l /etc/rc.d/ | grep $_e_name"
	return 1
}

install_openwrt_stack() {
	[ "$PLATFORM" = "openwrt" ] || return 0
	say "=== Состав для OpenWrt ==="

	# 1. ЗАПУСКАТЕЛЬ И АВТОЗАПУСК КЛИЕНТА.
	#
	# meridian-run (прежнее имя qwdtt-run) обязателен: procd не умеет передавать stdin, а клиент читает
	# оттуда команды, и ЧУЖАЯ СТРОКА ГАСИТ ЕГО (замер 10.09.2026). Плюс он
	# отдаёт клиенту путь конфига: без этого клиент ищет парковый
	# /opt/etc/qwdtt/qwdtt.conf, не находит и МОЛЧА берёт умолчания — все
	# одиннадцать настроек сразу.
	install_owrt_runner
	install_openwrt_part "qwdtt-init-openwrt" "$INITD_OPENWRT_DIR/qwdtt" 755 script
	# meridian-ctl для OpenWrt (5.64, 17.10.2026): управление клиентом без прежних внутренних имён в командах для людей.
	# Не обязателен для работы: нет в раздаче или не лёг — клиент и панель работают, об этом сказано.
	note_created "$INSTALL_DIR/meridian-ctl"
	owrt_otlozhit "$INSTALL_DIR/meridian-ctl"
	if fetch_to_target "meridian-ctl-openwrt" "$INSTALL_DIR/meridian-ctl" 500 script; then
		chmod 755 "$INSTALL_DIR/meridian-ctl" 2>/dev/null || true
		say "  поставлен: $INSTALL_DIR/meridian-ctl"
	else
		say "ВНИМАНИЕ: meridian-ctl не поставился — клиент и панель работают и без него (позже: повторить установку)"
	fi
	# Общая автонастройка каталога настроек dnsmasq (одна копия логики: установщик, meridian-ctl, кнопка «Обновить DNS»).
	note_created "$INSTALL_DIR/meridian-dns-confdir"
	owrt_otlozhit "$INSTALL_DIR/meridian-dns-confdir"
	if fetch_to_target "meridian-dns-confdir-openwrt" "$INSTALL_DIR/meridian-dns-confdir" 500 script; then
		chmod 755 "$INSTALL_DIR/meridian-dns-confdir" 2>/dev/null || true
		say "  поставлен: $INSTALL_DIR/meridian-dns-confdir"
	else
		say "ВНИМАНИЕ: meridian-dns-confdir не поставился — автонастройка DNS будет пропущена (повторите установку)"
	fi

	# 2. ЭКРАН: таблица, загрузчик, защита LAN, движок маршрута, предохранитель.
	# Таблица nft — НЕ ELF и НЕ обычный скрипт, но у неё есть шебанг
	# (#!/usr/sbin/nft -f), поэтому проверка «script» ей подходит: она смотрит
	# именно на шебанг, а не на права.
	# РЕЖИМЫ (Кот 1, блок BL, 27.09.2026): таблица с наборами белого режима,
	# её загрузчик и переключатель meridian-mode. Имена в раздаче — с
	# суффиксом -openwrt: прежние meridian.nft/meridian-nft остаются для
	# старых установщиков, и новое содержимое не должно уехать к ним молча.
	install_openwrt_part "meridian.nft-openwrt" "$CONF_DIR/meridian.nft" 644 script
	install_openwrt_part "meridian-nft-init-openwrt" "$INITD_OPENWRT_DIR/meridian-nft" 755 script
	install_openwrt_part "meridian-mode-openwrt" "$INSTALL_DIR/meridian-mode" 755 script
	install_owrt_hotplug_out
	# СНИМКИ «RU НАПРЯМУЮ» (белый режим, владелец 27.09.2026). Замороженные,
	# имя с датой: новый снимок — новое имя здесь, старый роутер не получит
	# другой список молча. Из них meridian-mode Кота 1 сам делает наборы
	# meridian_ru4/meridian_rudns4 и конфиг dnsmasq — у набора один хозяин.
	install_openwrt_part "ru-ranges-2026.08.18.txt" "$CONF_DIR/ru-ranges.txt" 644 list
	install_openwrt_part "ru-domains-2026.09.25.txt" "$CONF_DIR/ru-domains.txt" 644 list
	# Файл исключений из «RU напрямую» (18.10.2026): имя на роутере С ДАТОЙ — так его ищет движок по вшитому имени и сумме.
	# НЕОБЯЗАТЕЛЕН: нет в раздаче или не скачался — установка идёт дальше (не die, в отличие от install_openwrt_part).
	if fetch_to_target "ru-iskljucheniya-2026.10.18.txt" "$CONF_DIR/ru-iskljucheniya-2026.10.18.txt" 500 list; then
		chmod 644 "$CONF_DIR/ru-iskljucheniya-2026.10.18.txt" 2>/dev/null || true
		say "  поставлен: файл исключений RU напрямую"
	else
		say "Файл исключений RU напрямую не скачался — белый режим работает и без него"
	fi
	# ДОМЕННАЯ ПОЛОВИНА RU-напрямую (Кот 1, 27.09.2026): готовая политика для
	# meridian-dns, набор meridian_direct_dns4. meridian-dns читает её сам на
	# рестарте — отдельной команды не нужно. ru-domains.txt выше — источник для
	# будущей регенерации этого файла, сам он в дело не идёт.
	install_openwrt_part "meridian-dns-napryamuyu.yaml" "$CONF_DIR/meridian-dns-napryamuyu.yaml" 644 yaml
	install_openwrt_part "meridian-lan" "$INITD_OPENWRT_DIR/meridian-lan" 755 script
	install_openwrt_part "meridian-route-min" "$INITD_OPENWRT_DIR/meridian-route-min" 755 script
	install_openwrt_part "meridian-route-hold" "$INSTALL_DIR/meridian-route-hold" 755 script

	# 3. СЕРВЕР DNS — владелец модели доменов.
	install_openwrt_part "$(dist_name "meridian-dns-$ARCH")" "$INSTALL_DIR/meridian-dns" 755 elf
	install_openwrt_part "meridian-dns-init-openwrt" "$INITD_OPENWRT_DIR/meridian-dns" 755 script

	# ФАЙЛ МОДЕЛИ ДОМЕНОВ — установщик ставил бинарь и автозапуск сервера DNS, но
	# никогда не создавал файл, без которого сервер падает при старте (LoadRules
	# фатально завершается, procd уходит в респавн раз в 5 секунд — выглядит как
	# «не стартует», а на деле циклически падает). Найдено 14.09.2026 на живом
	# роутере владельца КОТОМ 1: /etc/qwdtt/meridian-dns.yaml просто не было.
	#
	# ИДЕМПОТЕНТНОСТЬ ОБЯЗАТЕЛЬНА: install.sh зовётся и на чистой установке, и на
	# обновлении уже настроенного роутера. Если файл уже есть — НЕ ТРОГАТЬ его
	# никогда, иначе обновление сотрёт реальный список доменов владельца поверх
	# пустого. Формат и путь — по слову КОТА 1 (владельца модели), точь-в-точь
	# как в его собственном shag3.
	mkdir -p "$CONF_DIR"
	if [ ! -f "$CONF_DIR/meridian-dns.yaml" ]; then
		echo "groups: []" > "$CONF_DIR/meridian-dns.yaml"
		chmod 644 "$CONF_DIR/meridian-dns.yaml"
		say "Файл модели доменов создан пустым: $CONF_DIR/meridian-dns.yaml"
	fi

	# 4. АВТОЗАПУСКИ. Порядок важен: сначала защита LAN и таблица, потом клиент,
	# потом маршрут по метке и сервер DNS. Клиент, поднятый раньше таблицы,
	# работает — но помечать его трафик будет нечем до первой перезагрузки.
	for _s in meridian-lan meridian-nft qwdtt meridian-route-min meridian-dns; do
		enable_openwrt_service "$_s" || OPENWRT_AUTOSTART_INCOMPLETE=1
	done
}

# ---------- зона файрвола qwdttraw: оба имени сети (5.65, 17.10.2026) ----------
# Клиент регистрирует в UCI сеть для RAW-туннеля; шаг переименования wdttraw → meridianraw (Кот 1) требует, чтобы в зоне
# masq-подмены qwdttraw список network держал ОБА имени, пока идёт переход: `wdttraw meridianraw`. Имя зоны qwdttraw и
# серверный TUN wdttraw0 НЕ меняются. Зону заводит служба клиента (qwdtt-init-openwrt.sh, ensure_masq_uci) — с обоими
# именами; здесь доводим уже СУЩЕСТВУЮЩУЮ зону: идемпотентно `uci add_list firewall.<зона>.network=meridianraw`, если его нет,
# ничего больше не трогая (ни другие сети зоны, ни поля, ни чужие правки). Зоны нет — создаёт служба, здесь не создаём.
# Нет uci или файла настроек экрана — молча выходим, ничего не ломаем. Проверка для человека:
#   uci show network | grep -E 'wdttraw|meridianraw' ; uci get firewall.<зона>.network
owrt_zona_raw_imena() {
	[ "${PLATFORM:-}" = "openwrt" ] || return 0
	command -v uci >/dev/null 2>&1 || return 0
	[ -f "${QWDTT_FIREWALL_CONF:-/etc/config/firewall}" ] || return 0
	_zr_z=$(uci show firewall 2>/dev/null | sed -n "s/^firewall\.\(@zone\[[0-9]*\]\|[A-Za-z0-9_]*\)\.name='qwdttraw'\$/\1/p" | head -n 1 || true)
	if [ -z "$_zr_z" ]; then
		say "межсетевой экран: зоны подмены адреса для RAW-туннеля ещё нет — её заведёт служба клиента сразу с двумя именами сети (прежним и новым)"
		return 0
	fi
	_zr_n=$(uci -q get "firewall.$_zr_z.network" 2>/dev/null || true)
	case " $_zr_n " in
		*" meridianraw "*) say "межсетевой экран: в зоне подмены адреса уже есть сеть meridianraw — менять нечего"; return 0 ;;
	esac
	if uci add_list "firewall.$_zr_z.network=meridianraw" >/dev/null 2>&1 && uci commit firewall >/dev/null 2>&1; then
		/etc/init.d/firewall reload >/dev/null 2>&1 || say "настройка экрана записана, но перезагрузка firewall не прошла — применится при следующем старте"
		say "межсетевой экран: в зону подмены адреса добавлена сеть meridianraw (остальное не тронуто)"
	else
		uci revert firewall >/dev/null 2>&1 || true
		say "ВНИМАНИЕ: не удалось добавить сеть meridianraw в зону подмены адреса — настройки экрана остались прежними (uci show firewall)"
	fi
	return 0
}

# ---------- заворот DNS после заливки списка: перезапуск сервера и проверка цепочки (5.66, 17.10.2026) ----------
# Находка: на чистой установке Keenetic (клиент 2) панель красным показывала «цепочки mangle MERIDIAN_DNS_MARK НЕТ». Цепочку
# создаёт meridian-dns в Install() ПРИ СТАРТЕ по списку наборов из конфига; без групп он отказывает (errNoSetsToMark) и повторно
# не пробует. В install.sh сервер DNS стартует РАНЬШЕ, чем zalit_spisok_po_umolchaniyu и telegram_po_umolchaniyu заведут группу
# «Свои маршруты» — то есть стартует без групп. Поэтому после обеих заливок сервер перезапускается (при старте Install()
# вызывается заново с актуальными наборами), ждём файл listen (как dns_itog), а на Keenetic ПРОВЕРЯЕМ результат делом:
#   iptables -t mangle -S MERIDIAN_DNS_MARK | grep -c match-set   — должно быть больше нуля.
# Исход — одной строкой «Заворот DNS: цепочка поставлена (помечается наборов K)» / «…не поставлена: <причина>», причина —
# из журнала сервера DNS («помечать нечего», «конфиг перечитан», «ВНИМАНИЕ»), а не молчание. На OpenWrt цепочки нет (режим
# «наполнение»: на :53 стоит dnsmasq, экран сервер не трогает) — там только перезапуск и ожидание listen.
zavorot_dns_posle_zalivki() {
	# Сервер DNS пропущен целиком (QWDTT_SKIP_DNS=1, только прогоны) — ничего не делаем, если прогон не подсунул свою службу.
	if [ "${QWDTT_SKIP_DNS:-0}" = "1" ] && [ -z "${QWDTT_DNS_INIT:-}" ]; then return 0; fi
	if [ "$PLATFORM" = "openwrt" ]; then
		_zi="${QWDTT_DNS_INIT:-$INITD_OPENWRT_DIR/meridian-dns}"
		_zl="${QWDTT_DNS_LISTEN:-/var/run/meridian-dns.listen}"
		_zg="${QWDTT_DNS_LOG:-/var/log/meridian-dns.log}"
	else
		_zi="${QWDTT_DNS_INIT:-/opt/etc/init.d/S81meridian-dns}"
		_zl="${QWDTT_DNS_LISTEN:-/opt/var/run/meridian-dns.listen}"
		_zg="${QWDTT_DNS_LOG:-/opt/var/log/meridian-dns.log}"
	fi
	if [ ! -x "$_zi" ]; then
		[ "$PLATFORM" = "openwrt" ] || etap "Заворот DNS: цепочка не поставлена: сервера DNS на роутере нет (доустановить: см. сообщения выше)"
		return 0
	fi
	_zw="${QWDTT_DNS_VAIT:-20}"
	# Старый файл listen не должен засчитаться за ответ нового запуска.
	rm -f "$_zl" 2>/dev/null || true
	"$_zi" restart >/dev/null 2>&1 || true
	_zn=0
	while [ "$_zn" -lt "$_zw" ] && [ ! -s "$_zl" ]; do _zn=$((_zn + 1)); sleep 1; done
	if [ ! -s "$_zl" ]; then
		if [ "$PLATFORM" = "openwrt" ]; then
			etap "Сервер DNS не ответил после перезапуска за $_zw с. Причина — в журнале: meridian-ctl log"
		else
			etap "Заворот DNS: цепочка не поставлена: сервер DNS не ответил после перезапуска за $_zw с (журнал: $_zg)"
		fi
		return 0
	fi
	if [ "$PLATFORM" = "openwrt" ]; then
		etap "Заворот DNS: на этой прошивке не используется (список доменов наполняет dnsmasq); сервер DNS перезапущен"
		return 0
	fi
	_zt=0; _zc=0
	while [ "$_zt" -lt "$_zw" ]; do
		_zc=$("${QWDTT_IPTABLES:-iptables}" -t mangle -S MERIDIAN_DNS_MARK 2>/dev/null | grep -c match-set || true)
		[ "${_zc:-0}" -gt 0 ] 2>/dev/null && break
		_zt=$((_zt + 1)); sleep 1
	done
	if [ "${_zc:-0}" -gt 0 ] 2>/dev/null; then
		_zk=$(sed -n 's/.*помечается наборов \([0-9][0-9]*\).*/\1/p' "$_zg" 2>/dev/null | tail -n 1 || true)
		etap "Заворот DNS: цепочка поставлена${_zk:+ (помечается наборов $_zk)}"
	else
		_zp=$(grep -E 'помечать нечего|конфиг перечитан|ВНИМАНИЕ' "$_zg" 2>/dev/null | tail -n 1 | sed 's/^[0-9][0-9-]* [0-9:]* [+-][0-9]* //' || true)
		etap "Заворот DNS: цепочка не поставлена: ${_zp:-в журнале сервера DNS нет объяснения ($_zg)}"
	fi
	return 0
}

# ---------- смена ключа: обязательный перезапуск клиента (5.65, 17.10.2026) ----------
# klient_zhiv — процесс клиента есть: в командной строке путь к его программе отдельным словом.
klient_zhiv() {
	for _kp in /proc/[0-9]*; do
		[ -r "$_kp/cmdline" ] || continue
		_kc=$( { tr '\0' ' ' < "$_kp/cmdline"; } 2>/dev/null || true)
		case " $_kc" in *" $BIN_PATH "*|*" $INSTALL_DIR/qwdtt "*) return 0 ;; esac
	done
	return 1
}
# klient_perezapustit_i_zhdat <строка при успехе> — init restart, ожидание до 30 с (QWDTT_PEREZAPUSK_VAIT) появления процесса
# клиента и его устойчивости (жив два опроса подряд), исход — одной строкой. Не фатально: установка при неудаче не
# отменяется, но человек услышит причину.
klient_perezapustit_i_zhdat() {
	_kt="${QWDTT_PEREZAPUSK_VAIT:-30}"
	_ki="${INITD:-}"
	if [ -z "$_ki" ] || [ ! -x "$_ki" ]; then
		if [ "$PLATFORM" = "openwrt" ]; then _ki="$INITD_OPENWRT_DIR/qwdtt"; else _ki="$INITD_ENTWARE_DIR/S99qwdtt"; fi
	fi
	if [ ! -x "$_ki" ]; then
		etap "Клиент не поднялся: нет службы клиента ($_ki). Повторите установку."
		return 0
	fi
	"$_ki" restart >/dev/null 2>&1 || true
	_kn=0; _ku=0; _kvid=0
	while [ "$_kn" -lt "$_kt" ]; do
		if klient_zhiv; then
			_kvid=1; _ku=$((_ku + 1))
			[ "$_ku" -ge 2 ] && break
		else
			[ "$_kvid" = 1 ] && break
			_ku=0
		fi
		_kn=$((_kn + 1)); sleep 1
	done
	if [ "$_ku" -ge 2 ]; then
		etap "$1"
	elif [ "$_kvid" = 1 ]; then
		etap "Клиент не поднялся: процесс упал сразу после запуска. Причина — в журнале: meridian-ctl log"
	else
		etap "Клиент не поднялся: процесс не появился за $_kt с. Причина — в журнале: meridian-ctl log"
	fi
	return 0
}
# klient_perezapustit_posle_smeny_klyucha — только если ключ в настройках СМЕНИЛСЯ в этом запуске.
klient_perezapustit_posle_smeny_klyucha() {
	[ "${KLYUCH_SMENEN:-0}" = 1 ] || return 0
	klient_perezapustit_i_zhdat "Клиент перезапущен с новым ключом"
}

# ---------- перезапуск клиента ТОЛЬКО при изменении (5.71, 18.10.2026) ----------
# Раньше обновление скриптов и починка рвали живую сессию абонента на 20-30 с и обнуляли набор адресов, даже когда клиент не
# менялся (клиент b5538d7d, 18.10 14:43:50, SIGTERM при 5.68 -> 5.69). Клиент читает при ЗАПУСКЕ: свой бинарь, запускатель,
# службу автозапуска и параметры из настроек. Снимаем отпечаток этого ДО замены файлов и сравниваем ПОСЛЕ. Служебные метки
# SCRIPTS_VER и CLIENT_VER (и комментарии) в отпечаток не входят: сами по себе перезапуска не требуют.
# Сомнение (нет sha256sum, нет прежнего отпечатка, не посчиталось) = перезапуск, как раньше: лучше лишний, чем клиент на
# старых файлах. Свежая установка (бинаря не было) перезапуска не требует: клиента запускает setup_initd.
KL_PREV=0; KL_F0=""; KL_P0=""; KL_ZHIV0=0
# klient_init_put — служба автозапуска клиента на этой платформе.
klient_init_put() {
	if [ "${PLATFORM:-}" = "openwrt" ]; then echo "$INITD_OPENWRT_DIR/qwdtt"; else echo "$INITD_ENTWARE_DIR/S99qwdtt"; fi
}
# klient_rabotaet — процесс клиента есть (по командной строке) или служба OpenWrt отвечает running.
klient_rabotaet() {
	klient_zhiv && return 0
	if [ "${PLATFORM:-}" = "openwrt" ] && [ -x "$INITD_OPENWRT_DIR/qwdtt" ]; then
		"$INITD_OPENWRT_DIR/qwdtt" status 2>/dev/null | grep -q running && return 0
	fi
	return 1
}
# klient_otpechatok_faily — сумма файлов, которые клиент читает при запуске: бинарь, запускатель (OpenWrt), служба.
klient_otpechatok_faily() {
	command -v sha256sum >/dev/null 2>&1 || return 1
	_of_run=""
	if [ "${PLATFORM:-}" = "openwrt" ]; then
		if [ -f "$INSTALL_DIR/meridian-run" ]; then _of_run="$INSTALL_DIR/meridian-run"; else _of_run="$INSTALL_DIR/qwdtt-run"; fi
	fi
	_of=""
	for _of_f in "$BIN_PATH" "$_of_run" "$(klient_init_put)"; do
		if [ -n "$_of_f" ] && [ -f "$_of_f" ]; then _of="$_of$(sha256sum "$_of_f" | awk '{print $1}')"; else _of="$_of-"; fi
		_of="$_of;"
	done
	printf '%s\n' "$_of" | sha256sum | awk '{print $1}'
}
# klient_otpechatok_parametry — сумма значений из настроек (все строки, кроме пустых, комментариев и меток версий).
klient_otpechatok_parametry() {
	command -v sha256sum >/dev/null 2>&1 || return 1
	[ -f "$CONF_FILE" ] || { printf '%s\n' "net-nastroek" | sha256sum | awk '{print $1}'; return 0; }
	{ awk '!/^[ \t]*(#|$)/ && !/^(SCRIPTS_VER|CLIENT_VER)=/' "$CONF_FILE" 2>/dev/null || true; } | sort | sha256sum | awk '{print $1}'
}
# klient_snimok_do — ДО любой замены. Свежая установка (бинаря нет): KL_PREV=0.
klient_snimok_do() {
	KL_PREV=0; KL_F0=""; KL_P0=""; KL_ZHIV0=0
	[ -f "$BIN_PATH" ] || return 0
	KL_PREV=1
	if klient_rabotaet; then KL_ZHIV0=1; fi
	KL_F0=$(klient_otpechatok_faily) || KL_F0=""
	KL_P0=$(klient_otpechatok_parametry) || KL_P0=""
	return 0
}
# klient_snimok_obnovit — клиент только что перезапущен со всем, что лежит на диске: прежняя точка отсчёта больше не нужна.
klient_snimok_obnovit() {
	KL_F0=$(klient_otpechatok_faily) || KL_F0=""
	KL_P0=$(klient_otpechatok_parametry) || KL_P0=""
}
# klient_izmenilsya_faily / _parametry — 0, если перезапуск нужен (изменилось ИЛИ не удалось сравнить).
klient_izmenilsya_faily() {
	[ "$KL_PREV" = 1 ] || return 1
	[ -n "$KL_F0" ] || return 0
	_i1=$(klient_otpechatok_faily) || _i1=""
	[ -n "$_i1" ] || return 0
	[ "$_i1" != "$KL_F0" ]
}
klient_izmenilsya_parametry() {
	[ "$KL_PREV" = 1 ] || return 1
	[ -n "$KL_P0" ] || return 0
	_i2=$(klient_otpechatok_parametry) || _i2=""
	[ -n "$_i2" ] || return 0
	[ "$_i2" != "$KL_P0" ]
}
KL_NEPEREZAP_TEKST="Клиент не перезапускался: его файлы и настройки не менялись"
# klient_perezapusk_pri_izmenenii — Entware (на OpenWrt то же делает owrt_perezapusk, со своим откатом). Смена ключа
# перезапускается отдельно (klient_perezapustit_posle_smeny_klyucha), второй раз не трогаем. Клиент не работал до установки —
# его запустил setup_initd с уже новыми файлами.
klient_perezapusk_pri_izmenenii() {
	[ "${PLATFORM:-}" = "openwrt" ] && return 0
	[ "${KLYUCH_SMENEN:-0}" = 1 ] && return 0
	[ "$KL_PREV" = 1 ] || return 0
	[ "$KL_ZHIV0" = 1 ] || return 0
	if klient_izmenilsya_faily || klient_izmenilsya_parametry; then
		klient_perezapustit_i_zhdat "Клиент перезапущен: его файлы или настройки изменились"
	else
		etap "$KL_NEPEREZAP_TEKST"
	fi
	return 0
}

# ---------- OpenWrt: DNS — диагностика, confdir, итог (5.64, 17.10.2026) ----------
# Белый режим и «Свои маршруты» по доменам кладут настройки доменов в каталог dnsmasq (confdir). По умолчанию каталог —
# /tmp/dnsmasq.<секция>.d, он пропадает при перезагрузке; нужен постоянный /etc/dnsmasq.d. Само правило и откат живут в ОДНОМ
# месте — meridian-dns-confdir (раздача: meridian-dns-confdir-openwrt): его зовут установщик, `meridian-ctl dns-confdir` и
# (после выпуска панели) кнопка «Обновить DNS». Здесь — только вызов, диагностика и итоговый абзац. ЗАМЕНЫ dnsmasq на
# dnsmasq-full в этом выпуске нет (решение 17.10.2026 по проверке Кота 1 на образе 25.12.5: `apk add dnsmasq-full` напрямую
# опасен — apk сначала удаляет старый dnsmasq, и при обрыве скачивания DNS пропадает); заготовка — только текстом в README.
# Признак поддержки nftset: ' nftset' С ПРОБЕЛОМ в `dnsmasq --version`: `grep -w nftset` совпадает и с «no-nftset»
# (дефис не входит в слово) — проверено на GNU grep и BusyBox.
DNSMASQ_BIN="${QWDTT_DNSMASQ_BIN:-dnsmasq}"
DNSMASQ_RELEASE="${QWDTT_OPENWRT_RELEASE:-/etc/openwrt_release}"
DNS_ITOG=""
dnsmasq_umeet_nftset() { "$DNSMASQ_BIN" --version 2>/dev/null | grep -q ' nftset'; }
# owrt_dns_diagnostika — только в журнал установки (на экран не идёт): что за система и что умеет dnsmasq.
owrt_dns_diagnostika() {
	_dd_rel=$(sed -n "s/^DISTRIB_DESCRIPTION=['\"]\(.*\)['\"]\$/\1/p" "$DNSMASQ_RELEASE" 2>/dev/null | head -n 1 || true)
	[ -n "$_dd_rel" ] || _dd_rel=$(sed -n "s/^DISTRIB_RELEASE=['\"]\(.*\)['\"]\$/\1/p" "$DNSMASQ_RELEASE" 2>/dev/null | head -n 1 || true)
	if command -v apk >/dev/null 2>&1; then _dd_pm=apk; elif command -v opkg >/dev/null 2>&1; then _dd_pm=opkg; else _dd_pm="нет"; fi
	_dd_ver=$("$DNSMASQ_BIN" --version 2>/dev/null | head -n 1 || true)
	if dnsmasq_umeet_nftset; then _dd_ns=да; else _dd_ns=нет; fi
	say "система: ${_dd_rel:-версия не прочиталась}; ядро $(uname -r 2>/dev/null || echo ?); менеджер пакетов: $_dd_pm; ${_dd_ver:-dnsmasq: версия не прочиталась}; nftset: $_dd_ns"
	_dd_h=$(grep -h 'HAVE_NFTSET' /var/log/meridian-dns.log 2>/dev/null | tail -n 1 || true)
	[ -z "$_dd_h" ] || say "сервер DNS: $_dd_h"
}
# owrt_dns_confdir — вызвать meridian-dns-confdir. 0 — настроено; 1 — нет, причина в DNS_ITOG.
owrt_dns_confdir() {
	DNS_ITOG=""
	_dc_tool="$INSTALL_DIR/meridian-dns-confdir"
	if [ ! -x "$_dc_tool" ]; then
		DNS_ITOG="файла автонастройки нет (повторите установку)"; return 1
	fi
	_dc_out=$("$_dc_tool" 2>&1 < /dev/null) && _dc_rc=0 || _dc_rc=$?
	_dc_last=$(printf '%s\n' "$_dc_out" | tail -n 1)
	say "meridian-dns-confdir (код $_dc_rc): $_dc_last"
	if [ "$_dc_rc" = 0 ]; then return 0; fi
	DNS_ITOG=$(printf '%s' "$_dc_last" | sed -n 's/^Автонастройка DNS не выполнена: \(.*\)\. Напишите в поддержку\.$/\1/p')
	[ -n "$DNS_ITOG" ] || DNS_ITOG="автонастройка вернула код $_dc_rc"
	return 1
}
# owrt_dns_avtonastrojka — один раз на OpenWrt; на экран — одна строка про автонастройку (если не вышла) и итоговый абзац.
owrt_dns_avtonastrojka() {
	[ "${PLATFORM:-}" = "openwrt" ] || return 0
	owrt_dns_diagnostika
	if owrt_dns_confdir; then
		if dnsmasq_umeet_nftset; then
			etap "Наполнение по доменам: работает"
		else
			etap "Наполнение по доменам: не работает: dnsmasq на роутере собран без поддержки nftset (его заменит обновление сервера DNS)"
		fi
	else
		etap "Автонастройка DNS не выполнена: $DNS_ITOG. Напишите в поддержку."
		etap "Наполнение по доменам: не работает: $DNS_ITOG"
	fi
	return 0
}

# ---------- OpenWrt: копии перед заменой, откат, перезапуск, анти-DPI ----------
#
# 27.09.2026, релиз OpenWrt Кота 1. До этого замена на OpenWrt шла mv поверх
# стоящего файла без копии, а службы только включались (enable) — обновление
# выглядело прошедшим, а работал старый код до перезагрузки.
OWRT_UNDO=""
OWRT_PREV_DIR="$BACKUP_DIR/prev"
ANTIDPI_DIR="${QWDTT_ANTIDPI_DIR:-/etc/meridian-antidpi}"
ANTIDPI_STATUS="${QWDTT_ANTIDPI_STATUS:-/var/run/meridian-antidpi.status}"

# owrt_otlozhit ФАЙЛ — снять копию того, что сейчас стоит (один раз за
# запуск). Жёсткая ссылка: ноль байт сейчас, а после mv нового поверх она
# держит прежний файл. Не вышла ссылка — cp -p и сверка размером.
owrt_otlozhit() {
	[ "${PLATFORM:-}" = "openwrt" ] || return 0
	[ -f "$1" ] || return 0
	case " $OWRT_UNDO " in *" $1|"*) return 0 ;; esac
	mkdir -p "$OWRT_PREV_DIR" 2>/dev/null || die "не создать каталог копий $OWRT_PREV_DIR"
	_o_bak="$OWRT_PREV_DIR/$(echo "$1" | tr '/' '_').prev"
	rm -f "$_o_bak" 2>/dev/null
	if ! ln -f "$1" "$_o_bak" 2>/dev/null; then
		cp -p "$1" "$_o_bak" 2>/dev/null \
			&& [ "$(wc -c < "$_o_bak")" = "$(wc -c < "$1")" ] \
			|| { rm -f "$_o_bak"; die "копия $1 не снялась или записалось не полностью — дальше не иду, живое не тронуто"; }
	fi
	OWRT_UNDO="$OWRT_UNDO $1|$_o_bak"
}

# owrt_vernut_vse — вернуть всё заменённое в этом запуске (только mv) и
# поднять экран заново: stop прежнего meridian-nft мог снести запрет утечки,
# держатель ставит его при старте.
owrt_vernut_vse() {
	[ -n "$OWRT_UNDO" ] || return 0
	echo "[meridian] возвращаю заменённое (только mv):" >&2
	for _o_p in $OWRT_UNDO; do
		_o_d="${_o_p%%|*}"; _o_b="${_o_p#*|}"
		[ -f "$_o_b" ] || continue
		mv -f "$_o_b" "$_o_d" 2>/dev/null && echo "[meridian]   вернул $_o_d" >&2
	done
	OWRT_UNDO=""
	if [ "${PLATFORM:-}" = "openwrt" ]; then
		[ -x "$INITD_OPENWRT_DIR/meridian-nft" ] && "$INITD_OPENWRT_DIR/meridian-nft" restart >/dev/null 2>&1 || true
		[ -x "$INITD_OPENWRT_DIR/meridian-route-min" ] && "$INITD_OPENWRT_DIR/meridian-route-min" restart >/dev/null 2>&1 || true
		[ -x "$INITD_OPENWRT_DIR/meridian-dns" ] && "$INITD_OPENWRT_DIR/meridian-dns" restart >/dev/null 2>&1 || true
	fi
	return 0
}

# owrt_snyat_kopii — после успеха копии не нужны: на флеше OpenWrt модули
# заняли бы место дважды.
owrt_snyat_kopii() {
	for _o_p in $OWRT_UNDO; do
		rm -f "${_o_p#*|}" 2>/dev/null
	done
	if [ -n "$OWRT_UNDO" ]; then say "копии прежних версий сняты: всё новое проверено"; fi
	OWRT_UNDO=""
	return 0
}

owrt_sha() { if [ -f "$1" ] && command -v sha256sum >/dev/null 2>&1; then sha256sum "$1" | awk '{print $1}'; fi; return 0; }
owrt_tunnel() { ping -c 1 -W 3 10.77.77.1 >/dev/null 2>&1 || ping -c 1 -W 3 10.78.77.1 >/dev/null 2>&1; }

# owrt_zapomnit — ДО замены клиента и панели: что стояло и жив ли туннель.
OWRT_KL_SHA0=""; OWRT_WEB_SHA0=""; OWRT_WEBI_SHA0=""; OWRT_TUN0=0
owrt_zapomnit() {
	[ "${PLATFORM:-}" = "openwrt" ] || return 0
	OWRT_KL_SHA0=$(owrt_sha "$BIN_PATH")
	[ -f "$CONF_DIR/meridian-mode.state" ] && OWRT_REZHIM_BYL=1
	OWRT_WEB_SHA0=$(owrt_sha "$INSTALL_DIR/qwdtt-web")
	OWRT_WEBI_SHA0=$(owrt_sha "$INITD_OPENWRT_DIR/qwdtt-web")
	if [ -n "$OWRT_KL_SHA0" ] && owrt_tunnel; then OWRT_TUN0=1; fi
	owrt_otlozhit "$BIN_PATH"
	owrt_otlozhit "$INSTALL_DIR/qwdtt-web"
}

owrt_pol() { nft list table inet meridian 2>/dev/null | grep -c meridian_pol || true; }

# ustanovit_antidpi_openwrt — анти-DPI Кота 1. Не валит установку: нет модулей
# ядра — не ставим и говорим; не поднялся — откатываем только его.
# all groups explicitly disabled; missing/unknown entries are treated as enabled.
owrt_white_mode_active() {
	[ -f "$CONF_DIR/meridian-mode.state" ] && [ "$(tr -d ' \t\r\n' < "$CONF_DIR/meridian-mode.state" 2>/dev/null)" = white ]
}

owrt_antidpi_all_groups_off() {
	for _ad_g in youtube discord cloudflare other social; do
		_ad_v=$(grep -E "^$_ad_g=" "$ANTIDPI_DIR/groups" 2>/dev/null | tail -1 | cut -d= -f2)
		case "$_ad_v" in 0|off) ;; *) return 1;; esac
	done
	return 0
}

# Match the engine compatibility list used by the OpenWrt controls OTA.
# Version text alone cannot prove strategy 4 support.
owrt_antidpi_engine_compatible() {
	_ad_eng_sum=$(sha256sum "$1" 2>/dev/null | awk '{print $1}')
	case "$_ad_eng_sum" in
		1fb1aea6faacd8f57180c7040cb804a5084f1bcb928b55809eabeada294d2f9b|2693828f087c2f16b9b80f83707d2c107d8a9bfdb87a1f9fb5780d5c6af75125|cdbf2e3bb573dccf71e1676c86114c2c0e29c70f59652b3b3037264d65f6c739|aca50771fdfba839470b3617e081000bbd09eeba37e391c10b8aebff560f131b|fcf4215e4043b8df1c13b53c8656596b8f748ca8c962695bdbcae63217deb030|4bdbd864f67bb71be1b9ba967b1b55a798db2b5a27ec58c50811f8b01c0cd0bc|f4270a9a3bbbfea7f67df28f8fb26d0f046f42c1f35bc18c5e20d2e7d64f3692|c8e5e0ceee70f4474915c4235786f6171ed416e674e6cb681465a9fefaad54da|2ed081b3aae79152dd70c84c78dd6d821423e186ccfb5158121902cc08d3494e|e87574c05caefe90c801dd5ab8c960628ebd6d54504ed47784e50c57a5840e4e|458dd4f39204530b42409af870481a886fed2334cb2fceeb5379058acad9df51|2b8e7e3806d5e7fd5655948fe48cf8506de4e20289e6d12fa2d37ad6a4be8186|8611f64626e25c0db39561d647ad33a23c9eca169db6a2c89040e5f3e606dc31|e2c590f049380257a02409c3ad849b7469ab56ae038b1a1010c3c9ac26aa1f0a|cc2e8d8af5e0f7be6349387469bb1322b09524339ef732e1c34987cad415da6c|c5dd237b0b6a3a28f3db18dcfb8687546a20671eb6f36ee45c119ed6bd4add10|21b977c9c3d6b6d2211275a2a14925fdd1bf03b4d0888510593968b968eddffa|2f4f7690feeee96bf20605622215b91fc5ff5ac90d2f192b100c899fe18b2313|5d348ed3754006250b61e379baf7980266b0b9565f07b466be72c03495b2789f|d0bc26dc8afd38af0c7cbe5883bf0f3457eb6a4ea49ba4bdc2648ac3221c2acd|d18310d59deb80f28822e3668a3ae398a9008077bfbe9a49576c108123f1ebd6|7145060bca21e09d6d931bb98c4b2131d07f4871dd955465bb5484c51842ebaa|024be336daaf392f1925acffe28f9fd906b96657255f833c3f7aff521b70ada8|6afc99993b8a410c11b62c4d45852aa3679389ada12015ceb4ba6f5c3361fa4b|dd2bbd6240dfbf27bed454ff44aa2b40db0d658b1a68b5cf0ac11fb61bdfb56c|178db8f860102487ed8003e8701e0b725b4737e462cf33976ce78098dd88b601|d982572ff7837c9363e25021571f8fa284c9248b5fea33281f2f1c4475d675fd|b3e637379616254e7effac26aa574c0adddfa864266b449a4d47e650e5aedebb|0685a10c27566a407d63c61798d6090d40d87356b17d727b5980f6294778a4b6|67320b066640e77c234a0bec03ca6911098fa820a8f747e75cbd6817f456ea6d|606e2ba6af2e60a228781eddcc7306b05cbd090b7dbfd3b8c5211e86b59f54e4|141868505e595ebe193e05bcdaf3bbb927a365653a613b6887d62525fb849b4f|86cfcd8c76bbe36c92214aa7124135ee93d461dc86a5b7bfe88190d58f907631|2ed2307eb434da0530bc2915494ffac835b68d92f39052bdef9dd32c48d2ef0c|5850b6884f7600356942aad584295ce6eb7f423aa0c8c79a8002d2c7aac0b7a1|cd8710ad03ed7c41abf22cb0937c3e4d928950cbf38d60166efba5d3f5fb08cd|66b847f5f0adbc294df7c613d9e692aa4612e61067c6d93da763f7d7964556d4|25f4f6d1475ad18b2c02fa51596e388db024ab0479dec1c949d84d042642cf5a|17598df2bad856260ed71e861e948829cc1409de1ca61ceb629b9aca22efd2d3|b3225db89a3f8aeede0d8296cd94143e8153a68909fdac128d5c5e7cda04fafe|04f98d8566755da7fdb887c027716a8cdf79ff83be0868849adb5941d2e7966d|95b2f995040e3dfd58da3df3eadc585c146097666cc48bbb472c3cfccad48b0d|87fd179ebb4b06a0a66fa12060cbc2f30e72d8d01abce5d77bf7792e076b74ee|63d53134083b33cbecdae01bc8e003993f1b572529bf894dbbb6d9f686f5d699|a42c5804e0cf18cff6deb354768e914a1a4d864519f2afcabb8ce7f63c7761be|b3f5747d9e428b507956cfc27f4d6cf60b675aa30e9ee1b3966be0b5dca95672|72aef4c28218824f90d79227b2a9bb8b1ae3b0fc10ba61bc5e89cfd467f4f2ad|f6edd8f72f91d7b651682ca80a69a2d5b4d4242834f9493449eb7e48609df647|903f25e8204543fa6ee4f5957d78551d6ba2fca0476a19c99fe447c244e8ee8c|3cd2b6f6614e2e2c7bcc0751db98c64a0665b8fd06224e29d0b589534227232d|b9c62285652e05a516bedab06a3804b9c05afee3e651d4661530c09692e34793|41ad66ceb09bf972d4a1a9176e3d717ddb65db98852c9ad2385911764f41f6e8|e8b5dc3dc23d259e34f9e0bcae3ff22801c29107786ea9c2eac0381c90a19d10|e4e1363b72b39d33d38474d9cb803a1c655e507b3fcfc2a951bbbbd666717092|d8c46b739a9f0e48a6cb92018281b5bd841fee73099bd778e4160e00273b5667|21309960d1c0ead444f2e98b413ad321281fee25ee8626ce0102dc06c7d58d4d|e11d81746aeb38b1a372483d23fef135be624a967d1649f6593f7190bf58d8cc|5d4d73207c4c493c94983dd676d8ba64da95ac59db8c165c47e79ae99b6646c2|cd322e7bd3203308eeac7832682bf3999f5cd46138037dd042b74626b79ccb88|7f4cd978f4c5c19fe534e170340c6e0c7228a173cd3b994811d0eef1233a1190|345b0f0e403c8f6760a3edd5e5429ac158e66f63aacdfa04dc38decbe785e692|ab76973ca1ea8bafc5c10f6120b124f0e1b4cdb269cf4991b93a18b512bdf533|f5a6558ccaa16aa5f53a10876cbb4e69dfa5b79a39f6adb2edb561382d9b5ca0|4b4fad1d0951568e3a85420cebcf564708cee55c9dc039c769b92c45cda2a494|48fd0d3b8e23fb20b4420d1c07d886e94e07bf614586b4dd0d85916b3a198f88|5aa7bfaed9a895ad043ce2c83490b8ed37bddf01d1aae52a4bdba1d8de020823|b5cda19fd788e446c1af9526f578fa976f11ce999836280dd571324026f4eeb3|d4a1cf511ece61fcd67d0d902d339178e21bc61ed60b5981dfaf27cb57b47552|07c8c49fb38ef8a1c46c80c7064f89ad8468c53dc6734daacf0f07f2cdb8db80|ca577256ec27f17946c990396fd69cef6f0a7ceea07609ce81fdec67d415932a|14c857467a04b38f202182fe39e8f9a5705c8eb75e5dab3049b812d851cc4c09|1e83e3041a63bfb719d140f71563a7f381c202ec69c3547593c0e8339d760335|87d8593ec8117e20ced795644e217f8f174cb262dd4e41f0619974584d075e24|702ba6ab9b221aac8251544dc400a144c45e4818d1767d6ddabb24917439a064|6a335876cc12a777fa5333f873af12e6096a74fd0e659283d0033caf46275fa5|28f4cdf5a1a12d13c7c92c44ff40b7a46659dbe3dc6ee4d5b7bcf39ef9393b9d|6b9dbe58edd8b74bea3322a861581f760e60cf1163317076b23d450cb5bf8a95|eb1dac7b80c4b44c97cf8e42919806f28056a04515cee942d5f193f3203fbeeb|8538462a355a8fe5a271d752c35a1e7236a768df4b0aeda88a97af10aaf7f3f9|5dfcc24ed5782cbec5791e5ba0908c105680b5f4f8901ef4671ab7e18125961e|44fa4666d919ba78d67f990b555485c5799ddb8e51052d64e1a3c3b8314f7f83|760727c16422f96f3b1df68d3291196ef225f4ca14ca5dfed4882777b96c5052|ef12e1ae344069aad0f1ccb5be8bb3638db7c76d3632c2c04e075e1efa6de313|18c3abaf92b58e06b77aed51a6365bb00ded03b90743944b5e88a53e09a2c9b2|b2e4ea027992c93e7008876c467d57d68ea802519e1c80fc63d0019007eae45c|5d1e50c7e0b21aa8c63d518e089d4035fae01b4b8d8c8276c2c19adfc51aff0a|719c8e7ab8d455edfd93a6e2cb553a24ef9544d411ff873699dec5e28537c671|734ac3ae4ef6ee1d01f0492672cf8955248d794f7d57c9844350ce642998ff1e|3b361fb61cbd5f4f8d4f000a90e18b8f59032779c6811368e5e2fed817074426|f4186727402169c417dab6b15b42f9f0937016c88bcf68d0255db88a64c9c8fe|6698ccb1ff8cdf29bafbe651b6b1e289a6f8fc389a8c638c983d63ccebb81598|aeef1107979d6e075017745e0121061249b308f8b6d53ea09ad14b1533769b76) return 0;;
		*) return 1;;
	esac
}

# Strict three-component numeric comparison; refuse malformed versions before calling.
owrt_antidpi_newer() {
	awk -v a="$1" -v b="$2" 'BEGIN { split(a,x,"."); split(b,y,"."); for (i=1;i<=3;i++) { if ((x[i]+0)>(y[i]+0)) exit 0; if ((x[i]+0)<(y[i]+0)) exit 1 } exit 1 }'
}

ustanovit_antidpi_openwrt() {
	say "=== Анти-DPI ==="
	_a_init="$INITD_OPENWRT_DIR/meridian-antidpi"
	_a_ctl="$INSTALL_DIR/meridian-antidpi-ctl"
	_a_engine="$INSTALL_DIR/meridian-antidpi"
	_a_marker="$ANTIDPI_DIR/all-groups-paused"
	_a_white_marker="$ANTIDPI_DIR/white-mode-paused"
	# Match the published 7.91 originals or our exact 7.92 candidate only.
	# Never replace third-party/custom local control or init scripts.
	for _ad_file in "$_a_ctl" "$_a_init"; do
		if [ -e "$_ad_file" ] || [ -L "$_ad_file" ]; then
			[ -f "$_ad_file" ] && [ ! -L "$_ad_file" ] || { say "  анти-DPI: нестандартный управляющий файл сохранён"; return 0; }
			_ad_sum=$(sha256sum "$_ad_file" 2>/dev/null | awk '{print $1}')
			case "$_ad_file:$_ad_sum" in
				"$_a_ctl:95748c42717ad88f5d32742ec2c6ed67647e2f0c55f1f6adf538bea2650c3e79"|"$_a_ctl:d0cb078b1924981fc974a43d2324552e322578d59a9afcadb51f2abd5fd5dd7a"|"$_a_ctl:debc6821cb2bb678c38fe95e4bb60f659ed30fd1e14e5afe983d969440cf0a21"|"$_a_ctl:c4c75d09025c82edc4f2a36be679d055211e0ebc94d8ab6cb7840e66327bfd8e"|"$_a_init:b6e565e90b2571d33d8076e2b1ec2f68bb10a6cd950b8cbb4158c11ebd86ebb5"|"$_a_init:575c4211ac5d64720d4720e31f1d106a5578df71ad70acb0143b1873ab92e76e"|"$_a_ctl:7890fa7fbe220d067f3f26685f1a20c966b6a1c681cf8f5c15a52e3bd575a59f"|"$_a_init:12863f69414e5cd8eaca02d3e525fe154b555a1a9e6629291f99925c8806616d") ;;
				*) say "  анти-DPI: неизвестная или изменённая версия управляющих файлов сохранена"; return 0;;
			esac
		fi
	done
	lsmod 2>/dev/null | grep -q '^nfnetlink_queue' || modprobe nfnetlink_queue 2>/dev/null || true
	lsmod 2>/dev/null | grep -q '^nft_queue' || modprobe nft_queue 2>/dev/null || true
	if ! lsmod 2>/dev/null | grep -q '^nft_queue'; then
		say "  модуля ядра nft_queue нет — ставлю пакет kmod-nft-queue"
		install_pkg_openwrt kmod-nft-queue || true
		modprobe nfnetlink_queue 2>/dev/null || true; modprobe nft_queue 2>/dev/null || true
	fi
	if ! lsmod 2>/dev/null | grep -q '^nft_queue' || ! lsmod 2>/dev/null | grep -q '^nfnetlink_queue'; then
		say "  анти-DPI НЕ ставлю: нет модулей ядра nfnetlink_queue/nft_queue (пакет kmod-nft-queue не встал). Остальное работает"
		return 0
	fi
	_a_undo0="$OWRT_UNDO"
	_a_prior_init=0; _a_prior_enabled=0; _a_prior_running=0; _a_prior_marker=0; _a_prior_white_marker=0
	[ -x "$_a_init" ] && { _a_prior_init=1; "$_a_init" enabled >/dev/null 2>&1 && _a_prior_enabled=1; }
	pidof meridian-antidpi >/dev/null 2>&1 && _a_prior_running=1
	[ -f "$_a_marker" ] && _a_prior_marker=1
	[ -f "$_a_white_marker" ] && _a_prior_white_marker=1
	# Never replace an unknown executable. Known legacy 2.3.4 builds may be
	# upgraded, but controls cannot be paired with them if the upgrade fails.
	_a_keep_engine=0; _a_update_engine=0; _a_stage=""
	if [ -e "$_a_engine" ] || [ -L "$_a_engine" ]; then
		[ -f "$_a_engine" ] && [ ! -L "$_a_engine" ] && [ -x "$_a_engine" ] || { say "  ВНИМАНИЕ: нестандартный двигатель anti-DPI сохранён"; return 0; }
		_a_ver=$("$_a_engine" -version 2>/dev/null) || { say "  ВНИМАНИЕ: не удалось проверить двигатель anti-DPI"; return 0; }
		echo "$_a_ver" | grep -Eq '^[0-9]+\.[0-9]+\.[0-9]+$' || { say "  ВНИМАНИЕ: неизвестная версия двигателя anti-DPI"; return 0; }
		_a_legacy=0
		if ! owrt_antidpi_engine_compatible "$_a_engine"; then
			_a_old_sha=$(owrt_sha "$_a_engine")
			case "$_a_old_sha:$_a_ver" in
				a71ad5c4aef1973879d525c415940f2a92af04a1c972e11f2961e466c80cff48:2.3.4|3639ef684de8d57a4bb0f6462828a4f1962c0bfb759182f3ce575c1cc77b95da:2.3.4) _a_legacy=1;;
				*) say "  ВНИМАНИЕ: неизвестный двигатель anti-DPI сохранён"; return 0;;
			esac
		fi
		_a_keep_engine=1
		_a_stage="$INSTALL_DIR/.antidpi-engine-candidate.$$"
		if fetch_to_target "$(dist_name "meridian-antidpi-$ARCH")" "$_a_stage" 500 elf && [ "${FETCH_VERIFIED:-0}" = 1 ] && owrt_antidpi_engine_compatible "$_a_stage"; then
			_a_candidate_ver=$("$_a_stage" -version 2>/dev/null) || _a_candidate_ver=""
			if echo "$_a_candidate_ver" | grep -Eq '^[0-9]+\.[0-9]+\.[0-9]+$' && owrt_antidpi_newer "$_a_candidate_ver" "$_a_ver"; then
				_a_update_engine=1
			else rm -f "$_a_stage"; _a_stage=""; fi
		else
			rm -f "$_a_stage"; _a_stage=""
			say "  ВНИМАНИЕ: свежий двигатель anti-DPI не прошёл проверку; прежний сохранён"
		fi
		if [ "$_a_legacy" = 1 ] && [ "$_a_update_engine" = 0 ]; then
			say "  ВНИМАНИЕ: старый двигатель anti-DPI не обновлён, контроллер сохранён"
			return 0
		fi
	fi
	# If stopped with enabled groups and no automatic-pause marker, respect the
	# existing stopped state (manual stop or process crash); do not start it.
	_a_manual_off=0
	if [ "$_a_prior_init" = 1 ] && [ "$_a_prior_running" = 0 ] && [ "$_a_prior_marker" = 0 ] && [ "$_a_prior_white_marker" = 0 ] && ! owrt_antidpi_all_groups_off; then
		_a_manual_off=1
	fi
	mkdir -p "$ANTIDPI_DIR" || die "не создать $ANTIDPI_DIR"
	_a_preflight_why=""
	if [ "$_a_update_engine" = 1 ]; then
		owrt_otlozhit "$_a_engine"
		if mv -f "$_a_stage" "$_a_engine"; then
			chmod 755 "$_a_engine" 2>/dev/null || _a_preflight_why="не сделать новый двигатель исполняемым"
			say "  двигатель anti-DPI обновлён: $_a_ver → $_a_candidate_ver"
		else
			rm -f "$_a_stage"
			_a_preflight_why="не заменить двигатель anti-DPI"
		fi
	fi
	if [ "$_a_keep_engine" = 0 ]; then
		install_openwrt_part "$(dist_name "meridian-antidpi-$ARCH")" "$_a_engine" 755 elf
		_a_new_ver=$("$_a_engine" -version 2>/dev/null) || _a_preflight_why="новый двигатель не запускается"
		if [ -z "$_a_preflight_why" ]; then
			echo "$_a_new_ver" | grep -Eq '^[0-9]+\.[0-9]+(\.[0-9]+)?$' || _a_preflight_why="новый двигатель не сообщил версию"
		fi
		if [ -z "$_a_preflight_why" ]; then
			owrt_antidpi_engine_compatible "$_a_engine" || _a_preflight_why="совместимость нового двигателя со стратегией 2 не подтверждена"
		fi
	else
		[ "$_a_update_engine" = 1 ] || say "  существующий двигатель $_a_ver сохранён"
	fi
	# Existing nft configuration may contain user-specific policy; preserve it.
	if [ -e "$ANTIDPI_DIR/antidpi.nft" ] || [ -L "$ANTIDPI_DIR/antidpi.nft" ]; then
		say "  существующие правила anti-DPI сохранены"
	else
		install_openwrt_part "meridian-antidpi.nft" "$ANTIDPI_DIR/antidpi.nft" 644 script
	fi
	install_openwrt_part "meridian-antidpi-init-openwrt-groups-792" "$_a_init" 755 script
	install_openwrt_part "meridian-antidpi-ctl-groups-792" "$INSTALL_DIR/meridian-antidpi-ctl" 755 script
	_a_nfq=""; _a_nfq_en=0; _a_nfq_run=0
	if [ "$_a_manual_off" = 0 ] && [ -z "$_a_preflight_why" ]; then
		for _a_f in "$INITD_OPENWRT_DIR"/*nfqws*; do [ -x "$_a_f" ] && { _a_nfq="$_a_f"; break; }; done
		if [ -n "$_a_nfq" ]; then
			if "$_a_nfq" enabled 2>/dev/null; then _a_nfq_en=1; "$_a_nfq" disable >/dev/null 2>&1 || true; fi
			if pidof nfqws2 >/dev/null 2>&1; then _a_nfq_run=1; "$_a_nfq" stop >/dev/null 2>&1 || true; fi
			say "  nfqws2: остановлен и выключен из автозапуска (не удалён; вернуть: $_a_nfq enable; $_a_nfq start)"
		fi
	fi
	_a_why="$_a_preflight_why"
	# When all groups are off the service deliberately has no process and no
	# nft table. Otherwise verify the ordinary running path, or preserve a
	# previously stopped service without silently starting it.
	if [ "$_a_manual_off" = 1 ] && [ -z "$_a_why" ]; then
		say "  анти-DPI ранее остановлен — состояние сохранено"
	elif [ -z "$_a_why" ]; then
		if [ "$_a_prior_init" = 0 ] || [ "$_a_prior_enabled" = 1 ]; then
			enable_openwrt_service meridian-antidpi || _a_why="не включился автозапуск anti-DPI"
		fi
		if [ -z "$_a_why" ]; then
			"$_a_init" restart >/dev/null 2>&1 || _a_why="служба anti-DPI не перезапустилась"
		fi
		if [ -z "$_a_why" ] && owrt_white_mode_active; then
			pidof meridian-antidpi >/dev/null 2>&1 && _a_why="белый режим активен, но двигатель запущен"
			_a_tables=$(nft list tables 2>/dev/null) || _a_why="не проверить nft таблицы"
			echo "$_a_tables" | grep -q '^table inet meridian_antidpi$' && _a_why="белый режим активен, но таблица осталась"
			if ! owrt_antidpi_all_groups_off; then [ -f "$_a_white_marker" ] || _a_why="пауза белого режима не сохранена"; fi
		elif [ -z "$_a_why" ] && owrt_antidpi_all_groups_off; then
			pidof meridian-antidpi >/dev/null 2>&1 && _a_why="все группы выключены, но двигатель запущен"
			_a_tables=$(nft list tables 2>/dev/null) || _a_why="не проверить nft таблицы"
			echo "$_a_tables" | grep -q '^table inet meridian_antidpi$' && _a_why="все группы выключены, но таблица осталась"
			[ -f "$_a_marker" ] || _a_why="пауза выключенных групп не сохранена"
		elif [ -z "$_a_why" ]; then
			_a_ok=0; _a_i=0
			while [ "$_a_i" -lt 10 ]; do
				[ -s "$ANTIDPI_STATUS" ] && { _a_ok=1; break; }
				_a_i=$((_a_i + 1)); sleep 1
			done
			[ "$_a_ok" = 1 ] || _a_why="движок не написал файл состояния за 10 с"
			[ -z "$_a_why" ] && ! pidof meridian-antidpi >/dev/null 2>&1 && _a_why="процесса meridian-antidpi нет"
			[ -z "$_a_why" ] && ! nft list chain inet meridian_antidpi post 2>/dev/null | grep -q 'queue.*301' && _a_why="в таблице нет правил очереди 301"
			[ -z "$_a_why" ] && ! grep -q '^queue=301$' "$ANTIDPI_STATUS" && _a_why="движок слушает не очередь 301"
		fi
	fi
	if [ -z "$_a_why" ]; then
		if [ "$_a_manual_off" = 1 ]; then :
		elif owrt_white_mode_active; then say "  анти-DPI установлен, белый режим активен — очередь снята"
		elif owrt_antidpi_all_groups_off; then say "  анти-DPI установлен, все группы выключены, очередь снята"
		else say "  анти-DPI работает (очередь 301, bypass)"; fi
		return 0
	fi
	say "  !!! анти-DPI не поднялся: $_a_why — возвращаю как было (logread -e antidpi)"
	"$_a_init" stop >/dev/null 2>&1 || true
	"$_a_init" disable >/dev/null 2>&1 || true
	nft delete table inet meridian_antidpi 2>/dev/null || true
	for _o_p in $OWRT_UNDO; do
		case " $_a_undo0 " in *" $_o_p "*) continue ;; esac
		mv -f "${_o_p#*|}" "${_o_p%%|*}" 2>/dev/null || true
	done
	OWRT_UNDO="$_a_undo0"
	for _a_f in "$_a_engine" "$INSTALL_DIR/meridian-antidpi-ctl" "$_a_init" "$ANTIDPI_DIR/antidpi.nft"; do
		case " $CREATED_LIST " in *" $_a_f "*) rm -f "$_a_f" ;; esac
	done
	if [ "$_a_prior_marker" = 1 ]; then (umask 077; : > "$_a_marker"); else rm -f "$_a_marker"; fi
	if [ "$_a_prior_white_marker" = 1 ]; then (umask 077; : > "$_a_white_marker"); else rm -f "$_a_white_marker"; fi
	if [ "$_a_prior_init" = 1 ] && [ -x "$_a_init" ]; then
		if [ "$_a_prior_enabled" = 1 ]; then "$_a_init" enable >/dev/null 2>&1 || true; else "$_a_init" disable >/dev/null 2>&1 || true; fi
		if [ "$_a_prior_running" = 1 ]; then "$_a_init" start >/dev/null 2>&1 || say "  !!! прежняя служба не запустилась после отката"; fi
	fi
	if [ "$_a_nfq_en" = 1 ]; then "$_a_nfq" enable >/dev/null 2>&1 || true; fi
	if [ "$_a_nfq_run" = 1 ]; then "$_a_nfq" start >/dev/null 2>&1 || true; fi
	return 0
}

# ---------- Список «Свои маршруты» по умолчанию ----------
# Владелец 30.09.2026: «залей домены и адреса с hero по умолчанию в список». Авария
# Xiaomi AX3000T: свежий роутер в чёрном режиме с ПУСТЫМ списком — туннель жив, а
# через него не идёт ничего, и это выглядит как «VPN не работает».
# ЗАЛИВАЕМ ОДИН РАЗ и ТОЛЬКО В ПУСТУЮ группу: метка .spisok-po-umolchaniyu рядом с
# моделью доменов. Есть домены — только ставим метку и ничего не трогаем; удалённое
# человеком обновление назад не вернёт. Список — тот же, что шлёт бот (держать в синхроне).
SPISOK_PO_UMOLCHANIYU="claude.ai binance.com console.anthropic.com aistudio.google.com suno-data-uploads.s3.amazonaws.com googleusercontent.com auth0.openai.com payoneer.com telegram.me sonarworks.com featuregates.org auth.openai.com makersuite.google.com deepmind.google livekit.cloud tutamail.com anthropic.com patreon.com platform.claude.com gemini.google.com openai.com oaistatic.com cdn.oaistatic.com web.whatsapp.com canva.com generativelanguage.googleapis.com docs.anthropic.com support.claude.com tuta.com bard.google.com chatgpt.com statsigapi.net claudeusercontent.com claude.com deepmind.com t.me oaiusercontent.com"
# ВАЖНО: в установщике set -e, а `grep -c` на ПУСТОЙ группе печатает 0 и возвращает код 1 — без `|| true`
# скрипт обрывался на чистом роутере (01.10.2026, второй Xiaomi): список не заливался, итог «Готово»
# не печатался, m.sh выходил с кодом 1. Проверять надо именно пустую группу.
# klyuch_proverit — 17.10.2026 (владелец: «нужна проверка на корректность ключа при установке и дальше не пускать»).
# Живой случай: Keenetic поставлен с ключом, которого шлюз не знает (истёк или скопирован не тот). Установка прошла
# «успешно», туннель не поднимался ни одним путём, клиент писал «нет скорости». Теперь ключ спрашиваем у сервера
# ключей ДО записи конфига, и итог ВСЕГДА назван одной строкой: «Ключ принят…», «Ошибка: …» или «Ключ не проверен…».
# Публичный GET /v1/key (тот же, что раньше спрашивал tarif_klyucha): status=answered — сервер ответил; verdict —
# ok/expired/revoked/deleted/deactivated/rotated/unknown; tier — "basic" у Базового (у Премиума поля нет); trial;
# expires_at (0 — бессрочный); bound — none/this/other относительно переданного device_id (на сервере у роутера
# хранится ровно DEVICE_ID из конфига, так что переустановка того же роутера даёт this).
# Негодно для роутера (код 1, причина в KLYUCH_POCHEMU): любой verdict, кроме ok; ключ привязан к другому устройству;
# тариф Базовый (владелец 17.10.2026: на роутер — только Премиум, как было до базового тарифа).
# Сервер НЕ ответил (сеть, wget без TLS) — проверить нечем, установку не держим, как до 17.10.
# Сам ключ не печатается нигде: в адресе он уходит только загрузчику, вывод загрузчика глушится.
KLYUCH_URL="${MERIDIAN_KEYCHECK_URL:-https://cdn.jincomputers.win/v1/key}"
KLYUCH_BOT="@jincomputers_bot"
KLYUCH_OTVET=""
KLYUCH_POCHEMU=""
KLYUCH_OTKAZ=0

# Файлы дистрибутива могут скачиваться с редиректом. Для ключа это недопустимо.
# Только проверяемый HTTPS, один вызов на операцию. Урезанному wget без запрета
# перенаправлений ключ не передаём. На Keenetic таймаут задаёт run_limited.
MERIDIAN_API_TOOL=""
MERIDIAN_API_BASE=""

MERIDIAN_INSTALLED_CLIENT=""
MERIDIAN_ALIAS=""
meridian_client_pin() {
	case "$1" in
		meridian-4.3.29.3-arm64) echo '512c0d4f8c7c2bb13361828d05bb49b4f750bc23406ec0ee2a57cd09f4aa6afd' ;;
		meridian-4.3.29.3-armv7) echo '6815621a2626f0f92e1e6823138ec54032c22e51cf296c4935329aed38c5a5c5' ;;
		meridian-4.3.29.3-mips) echo '54e90307c293b729e0c98b99954fb59c0f475d30de221a72a787c9c8e451e3d8' ;;
		meridian-4.3.29.3-mipsle) echo '8c4b076684b0d1c9660820acd62fd990e1074ee1cac3c8768af7909070662f69' ;;
		meridian-4.3.29.3-mips64) echo '2c03f3df5cf4cce4ce4a46e5865ce575a19cafc46366e56a243d9a027b5aaee3' ;;
		meridian-4.3.29.3-x86) echo '1b322883e7175980137fda43bea2892eef06da472fd87fc6a53588442b563272' ;;
		meridian-4.3.29.3-x86_64) echo 'c5331367a9832fe5511f1e3ead397119ed75b901b2ea20262fe9d846e18176a0' ;;
		*) return 1 ;;
	esac
}

# Entware replaces a single executable. Keep its verified predecessor on the
# same filesystem until the final path passes -version. No configuration edits
# happen between creating and releasing this copy.
MERIDIAN_PREV_DIR=""
meridian_keep_previous() {
	[ "$PLATFORM" = entware ] && [ "$MERIDIAN_BEFORE_CLIENT" != empty ] || return 0
	[ -z "$MERIDIAN_PREV_DIR" ] || return 1
	_mkp=$(mktemp -d "$INSTALL_DIR/.meridian-previous.XXXXXXXX") || return 1
	_mkp_file="$_mkp/client"
	if ln "$BIN_PATH" "$_mkp_file" 2>/dev/null || cp -p "$BIN_PATH" "$_mkp_file" 2>/dev/null; then
		if [ -f "$_mkp_file" ] && [ ! -L "$_mkp_file" ] && _mkp_sha=$(sha256sum "$_mkp_file") && [ "${_mkp_sha%% *}" = "$MERIDIAN_BEFORE_CLIENT" ]; then
			MERIDIAN_PREV_DIR=$_mkp
			return 0
		fi
	fi
	rm -f "$_mkp_file" 2>/dev/null || :
	rmdir "$_mkp" 2>/dev/null || :
	return 1
}
meridian_release_previous() {
	[ -n "$MERIDIAN_PREV_DIR" ] || return 0
	_mrp_dir=$MERIDIAN_PREV_DIR
	MERIDIAN_PREV_DIR=""
	rm -f "$_mrp_dir/client" && rmdir "$_mrp_dir" || say "Сохранена копия клиента в $_mrp_dir"
}
meridian_recover_previous() {
	[ -n "$MERIDIAN_PREV_DIR" ] || return 0
	_mrp_b="$MERIDIAN_PREV_DIR/client"
	_mrp_now=$(meridian_current_client) || _mrp_now=unknown
	if [ "$_mrp_now" = "$MERIDIAN_BEFORE_CLIENT" ]; then
		meridian_release_previous
		return 0
	fi
	if [ "$_mrp_now" = "$(meridian_client_pin "meridian-4.3.29.3-$ARCH")" ] &&
	   meridian_standard_install_ok && [ -f "$_mrp_b" ] && [ ! -L "$_mrp_b" ] &&
	   _mrp_sha=$(sha256sum "$_mrp_b") && [ "${_mrp_sha%% *}" = "$MERIDIAN_BEFORE_CLIENT" ] &&
	   [ "$(meridian_current_client)" = "$_mrp_now" ] && mv -f "$_mrp_b" "$BIN_PATH" &&
	   [ "$(meridian_current_client)" = "$MERIDIAN_BEFORE_CLIENT" ]; then
		rmdir "$MERIDIAN_PREV_DIR" 2>/dev/null || :
		MERIDIAN_PREV_DIR=""
		echo "[meridian] Восстановлен прежний файл клиента." >&2
	else
		echo "[meridian] Не удалось подтвердить возврат клиента. Проверьте $BIN_PATH и $_mrp_b." >&2
	fi
	return 0
}

meridian_target_unchanged() {
	if [ -n "${MERIDIAN_ALIAS:-}" ]; then
		[ -L "$INSTALL_DIR/qwdtt" ] && [ "$(readlink "$INSTALL_DIR/qwdtt")" = "$MERIDIAN_ALIAS" ] && [ "$BIN_PATH" = "$INSTALL_DIR/meridian" ]
	else
		[ ! -L "$BIN_PATH" ]
	fi
}
meridian_checked_version() (
	[ -x "$1" ] && [ -f "$1" ] && [ ! -L "$1" ] || exit 1
	_cv=$(run_limited 15 "$1" -version < /dev/null 2>/dev/null | head -n 1 | tr -d '\r\n ') || exit 1
	case "$_cv" in [0-9]*.[0-9]*) exit 0 ;; *) exit 1 ;; esac
)
meridian_current_client() (
	meridian_target_unchanged || exit 1
	if [ ! -e "$BIN_PATH" ] && [ ! -L "$BIN_PATH" ]; then echo empty; exit 0; fi
	[ -f "$BIN_PATH" ] && [ ! -L "$BIN_PATH" ] || exit 1
	_sum=$(sha256sum "$BIN_PATH" 2>/dev/null) || exit 1
	_sum=${_sum%% *}
	case "$_sum" in ''|*[!0-9a-f]*) exit 1 ;; esac
	[ "${#_sum}" -eq 64 ] || exit 1
	printf '%s\n' "$_sum"
)
meridian_client_preflight() {
	[ "$QWDTT_CHANNEL" = bin ] || return 0
	command -v sha256sum >/dev/null 2>&1 || die "Для проверки клиента нужен sha256sum."
	meridian_standard_install_ok || die "Фоновое обновление клиента уже выполняется. Повторите попытку через минуту."
	if [ "$BIN_PATH" = "$INSTALL_DIR/qwdtt" ] && [ -L "$BIN_PATH" ]; then
		MERIDIAN_ALIAS=$(readlink "$BIN_PATH") || die "Не прочитать ссылку клиента."
		case "$MERIDIAN_ALIAS" in
			meridian|./meridian|"$INSTALL_DIR/meridian") BIN_PATH="$INSTALL_DIR/meridian" ;;
			*) die "Неизвестная ссылка на клиент. Установка остановлена." ;;
		esac
		[ -f "$BIN_PATH" ] && [ ! -L "$BIN_PATH" ] || die "Нет обычного файла клиента."
	fi
	MERIDIAN_BEFORE_CLIENT=$(meridian_current_client) || die "Не удалось прочитать текущий файл клиента. Установка остановлена."
}

meridian_api_tool() {
	_mat_ver=$(klient_versiya_fakt)
	case "$_mat_ver" in
		4.3.29.3|4.3.39|4.3.[4-9]*|4.[4-9]*|[5-9]*)
			if [ -z "${MERIDIAN_KEYCHECK_URL:-}" ] && [ -z "${MERIDIAN_RELAY_LINKS_URL:-}" ]; then
				MERIDIAN_API_TOOL=meridian
				return 0
			fi ;;
	esac
	if command -v curl >/dev/null 2>&1; then MERIDIAN_API_TOOL=curl; return 0; fi
	for _ma_w in wget wget-ssl; do
		command -v "$_ma_w" >/dev/null 2>&1 || continue
		_ma_v=$(run_limited 3 "$_ma_w" --no-config --max-redirect=0 --tries=1 --save-headers --version 2>/dev/null) || continue
		case "$_ma_v" in "GNU Wget "*) MERIDIAN_API_TOOL=$_ma_w; return 0 ;; esac
	done
	return 1
}

# meridian_api_request секунды URL [JSON для POST]. В аргументах загрузчика
# нет ключа. Временный каталог доступен только владельцу и удаляется при выходе.
meridian_api_request() (
	_ma_sec=$1; _ma_url=$2
	case "$_ma_url" in *[[:space:][:cntrl:]]*|*'"'*|*'\'*|*'#'*|*'@'*) exit 1 ;; https://[a-zA-Z0-9[]*) ;; *) exit 1 ;; esac
	umask 077
	_ma_tmp=$(mktemp -d "${TMPDIR:-/tmp}/meridian-api.XXXXXXXX") || exit 1
	trap 'rm -f "$_ma_tmp/url" "$_ma_tmp/post" "$_ma_tmp/reply"; rmdir "$_ma_tmp"' 0
	trap 'exit 1' HUP INT TERM
	ulimit -f 64 2>/dev/null || :
	if [ "$#" = 3 ]; then
		printf '%s' "$3" > "$_ma_tmp/post" || exit 1
	fi
	set --
	if [ "$MERIDIAN_API_TOOL" = meridian ]; then
		# run_limited starts its child in the background. Re-open stdin in that
		# child so a shell cannot substitute /dev/null or consume the terminal.
		printf '%s\n' "$_ma_url" > "$_ma_tmp/url" || exit 1
		[ ! -f "$_ma_tmp/post" ] || cat "$_ma_tmp/post" >> "$_ma_tmp/url" || exit 1
		run_limited "$_ma_sec" sh -c 'exec "$1" --installer-api < "$2"' sh "$BIN_PATH" "$_ma_tmp/url" || exit 1
	elif [ "$MERIDIAN_API_TOOL" = curl ]; then
		printf 'url = "%s"\n' "$_ma_url" > "$_ma_tmp/url" || exit 1
		if [ -f "$_ma_tmp/post" ]; then
			set -- -H 'Content-Type: application/json' --data-binary "@$_ma_tmp/post"
		fi
		_ma_code=$(run_limited "$_ma_sec" curl -q -gfsS --proto '=https' --max-redirs 0 --retry 0 \
			--connect-timeout 5 --max-time "$_ma_sec" -w '%{http_code}' -o "$_ma_tmp/reply" "$@" -K "$_ma_tmp/url") || exit 1
		[ "$_ma_code" = 200 ] || exit 1
		cat "$_ma_tmp/reply"
	else
		case "$MERIDIAN_API_TOOL" in wget|wget-ssl) ;; *) exit 1 ;; esac
		printf '%s\n' "$_ma_url" > "$_ma_tmp/url" || exit 1
		if [ -f "$_ma_tmp/post" ]; then
			set -- --header='Content-Type: application/json' --post-file="$_ma_tmp/post"
		fi
		run_limited "$_ma_sec" "$MERIDIAN_API_TOOL" --no-config --max-redirect=0 --tries=1 --save-headers \
			-q -O "$_ma_tmp/reply" "$@" -i "$_ma_tmp/url" || exit 1
		awk 'NR==1 && ($1 !~ /^HTTP\// || $2 != "200") {exit 1}
			body {print; next} /^\r?$/ {body=1} END {if(!body) exit 1}' "$_ma_tmp/reply"
	fi
)

# Установщик работает и без jq. Проверяем поля верхнего уровня, сохраняя
# пробелы в строках. Вложенные данные партнёра не задают вердикт или тариф.
meridian_api_answer() {
	LC_ALL=C awk -v op="$1" '
	function token(    t) {
		sub(/^[[:space:]]+/, "", s)
		if (!match(s, /^("([^"\\[:cntrl:]]|\\.)*"|-?(0|[1-9][0-9]*)(\.[0-9]+)?([Ee][+-]?[0-9]+)?|true|false|null|[][{}:,])/)) exit 1
		t=substr(s,1,RLENGTH); s=substr(s,RLENGTH+1); return t
	}
	function value(t,d,    x,k,last) {
		if (d>12 || t=="]" || t=="}" || t==":" || t==",") exit 1
		if (t!="{" && t!="[") return
		last=(t=="{" ? "}" : "]")
		x=token()
		if (x==last) return
		while (1) {
			if (t=="{") {
				if (substr(x,1,1)!="\"" || token()!=":") exit 1
				k=substr(x,2,length(x)-2)
				x=token()
				if (d==1) {
					if (k in field || index(k,"\\")) exit 1
					field[k]=x
				}
			}
			value(x,d+1)
			x=token()
			if (x==last) return
			if (x!=",") exit 1
			x=token()
		}
	}
	{ s=s $0 "\n" }
	END {
		if (token()!="{") exit 1
		value("{",1)
		if (s !~ /^[[:space:]]*$/ || field["status"]!="\"answered\"") exit 1
		if (("stale" in field) && field["stale"]!="false") exit 1
		if ((op=="health" || ("contract" in field)) && field["contract"]!="\"v1\"") exit 1
		if (op=="health") exit 0
		printf "{\"status\":\"answered\""
		for (k in field)
			if (k ~ /^(verdict|message|expires_at|trial|bound|tier)$/) printf ",\"%s\":%s",k,field[k]
		print "}"
	}'
}

meridian_api_select() {
	MERIDIAN_API_BASE=""
	meridian_api_tool || return 1
	# Ручной адрес проверки не подменяем и не обращаемся к штатным API
	# со стенда. Для произвольного пути ссылок есть MERIDIAN_RELAY_LINKS_URL.
	if [ -n "${MERIDIAN_KEYCHECK_URL:-}" ]; then
		case "$KLYUCH_URL" in
			https://*/v1/key) MERIDIAN_API_BASE=${KLYUCH_URL%/v1/key} ;;
			https://*) ;;
			*) return 1 ;;
		esac
		return 0
	fi
	for _ma_base in https://cdn.jincomputers.win https://api-ru.meridianvpn.org https://api-fr.meridianvpn.org; do
		_ma_health=$(meridian_api_request 5 "$_ma_base/v1/health" 2>/dev/null) || continue
		printf '%s\n' "$_ma_health" | meridian_api_answer health || continue
		MERIDIAN_API_BASE=$_ma_base
		KLYUCH_URL="$_ma_base/v1/key"
		return 0
	done
	return 1
}

# klyuch_data <unix> — дата по Москве (дд.мм.гггг); пусто, если date этой сборки BusyBox не понимает «-d @».
klyuch_data() {
	_kd=$(TZ=MSK-3 date -d "@$1" +%d.%m.%Y 2>/dev/null || true)
	case "$_kd" in [0-9][0-9].[0-9][0-9].[0-9][0-9][0-9][0-9]) printf '%s' "$_kd" ;; esac
	return 0
}
# klyuch_up_id — метка ключа для ссылки «Повысить до Премиума» в боте: первые 8 байт sha256("meridian-up-v1:"+ключ)
# в hex (как у бота и панели; вектор: stendKEY1 -> 9eeca08fd33ef2d2). Нет sha256sum — пусто, ссылка без метки.
klyuch_up_id() {
	command -v sha256sum >/dev/null 2>&1 || return 0
	_ku=$(printf '%s' "meridian-up-v1:$1" | sha256sum 2>/dev/null | cut -c1-16 || true)
	case "$_ku" in *[!0-9a-f]*|"") return 0 ;; esac
	[ "$(printf '%s' "$_ku" | wc -c | tr -d ' ')" = 16 ] && printf '%s' "$_ku"
	return 0
}
klyuch_pole() { # klyuch_pole ИМЯ — строковое поле ответа
	printf '%s' "$KLYUCH_OTVET" | sed -n "s/.*\"$1\":\"\([^\"]*\)\".*/\1/p" | tr -d '\000-\037' || true
}
klyuch_proverit() {
	KLYUCH_OTVET=""; KLYUCH_POCHEMU=""
	# Ключ, вставленный из письма или бота, часто приезжает с пробелом или переводом строки по краям.
	if ! PASSWORD=$(printf '%s' "$PASSWORD" | LC_ALL=C sed 's/^[[:space:]]*//;s/[[:space:]]*$//'); then
		KLYUCH_POCHEMU="не удалось прочитать ключ"; return 1
	fi
	case "$PASSWORD" in
		"") KLYUCH_POCHEMU="ключ не введён"; return 1 ;;
		*[!abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_-]*)
			KLYUCH_POCHEMU="в ключе есть недопустимые символы. Вставьте только ключ целиком без кавычек и пробелов внутри"
			return 1 ;;
	esac
	if [ -n "${QWDTT_OFFLINE_DIR:-}" ] && [ "${QWDTT_ONLINE_KEYCHECK:-0}" != 1 ]; then
		etap "Офлайн-установка: проверку ключа на сервере выполнит панель после поднятия туннеля."
		return 0
	fi
	if meridian_api_select; then
		_kq="$KLYUCH_URL?key=$PASSWORD"
		case "${DEVICE_ID:-}" in ""|*[!A-Za-z0-9_-]*) ;; *) _kq="$_kq&device_id=$DEVICE_ID" ;; esac
		_hw=""
		if [ -n "${HW_ID_FILE:-}" ] && [ -r "$HW_ID_FILE" ]; then
			_hw=$(head -n1 "$HW_ID_FILE" 2>/dev/null | tr -d '\r\n ')
		fi
		case "$_hw" in ""|*[!0-9a-f]*) ;; *) _kq="$_kq&hw=$_hw" ;; esac
		if _kr=$(meridian_api_request 20 "$_kq" 2>/dev/null); then
			KLYUCH_OTVET=$(printf '%s\n' "$_kr" | meridian_api_answer key) || KLYUCH_OTVET=""
		fi
		_kq=""; _kr=""; _hw=""
	fi
	if [ -z "$KLYUCH_OTVET" ]; then
		etap "Ключ не проверен. Не удалось получить актуальный ответ сервера. Продолжаю установку, панель проверит ключ после запуска."
		return 0
	fi
	_kv=$(klyuch_pole verdict)
	_km=$(klyuch_pole message)
	_ke=$(printf '%s' "$KLYUCH_OTVET" | sed -n 's/.*"expires_at":\([0-9]*\).*/\1/p' || true)
	_kdt=""
	case "$_ke" in ""|0) ;; *) _kdt=$(klyuch_data "$_ke") ;; esac
	# Дата из фразы сервера — запасной вариант (у снятого ключа срока в ответе нет, он только в тексте).
	[ -n "$_kdt" ] || _kdt=$(printf '%s' "$_km" | sed -n 's/.*\([0-9][0-9]\.[0-9][0-9]\.[0-9][0-9][0-9][0-9]\).*/\1/p' || true)
	_ktr=0; case "$KLYUCH_OTVET" in *'"trial":true'*) _ktr=1 ;; esac
	case "$_kv" in
		ok) ;;
		unknown) KLYUCH_POCHEMU="ключ некорректен — такого ключа нет. Проверьте, что скопировали его целиком"; return 1 ;;
		expired)
			if [ "$_ktr" = 1 ]; then
				KLYUCH_POCHEMU="пробный период закончился${_kdt:+ $_kdt}. Купите ключ в боте $KLYUCH_BOT"
			else
				KLYUCH_POCHEMU="срок ключа истёк${_kdt:+ $_kdt}. Продлите его в боте $KLYUCH_BOT"
			fi
			return 1 ;;
		revoked|deleted) KLYUCH_POCHEMU="ключ отключён${_km:+ ($_km)}. Напишите в поддержку"; return 1 ;;
		deactivated) KLYUCH_POCHEMU="ключ отключён. Напишите в поддержку"; return 1 ;;
		rotated) KLYUCH_POCHEMU="этот ключ заменён новым при перепривязке — возьмите новый ключ в боте $KLYUCH_BOT"; return 1 ;;
		*)
			etap "Ключ не проверен: сервер ключей ответил непонятно (${_kv:-без вывода}). Продолжаю; панель проверит ключ после запуска."
			return 0 ;;
	esac
	case "$KLYUCH_OTVET" in
		*'"bound":"other"'*)
			KLYUCH_POCHEMU="ключ привязан к другому устройству. Для роутера нужен отдельный ключ (докупить в боте $KLYUCH_BOT) или отвяжите ключ от прежнего устройства"
			return 1 ;;
	esac
	case "$KLYUCH_OTVET" in
		*'"tier":"basic"'*)
			_kup=$(klyuch_up_id "$PASSWORD")
			if [ -n "$_kup" ]; then _kss="https://t.me/jincomputers_bot?start=up_$_kup"; else _kss="https://t.me/jincomputers_bot"; fi
			KLYUCH_POCHEMU="ключ тарифа Базовый — на роутер ставится только ключ Премиум. Повысить ключ до Премиума можно в боте $KLYUCH_BOT ($_kss) — ключ останется прежним. Или введите ключ Премиум"
			return 1 ;;
	esac
	if [ -n "$_kdt" ]; then _kdo="до $_kdt"; else _kdo="бессрочный"; fi
	if [ "$_ktr" = 1 ]; then
		etap "Ключ принят. Пробный ключ${_kdt:+ до $_kdt}."
		etap "  Тариф Премиум: белый и чёрный режим, комнаты DION, личная поддержка."
	elif [ -n "$_kdt" ]; then
		etap "Ключ принят. Тариф Премиум до $_kdt: белый и чёрный режим, комнаты DION, личная поддержка."
	else
		etap "Ключ принят. Тариф Премиум (бессрочный): белый и чёрный режим, комнаты DION, личная поддержка."
	fi
	return 0
}
# belyj_po_umolchaniyu — белый режим (через туннель всё, кроме RU) сразу после установки. 06.10.2026.
# ТОЛЬКО на роутере, где маршрутизацию ещё никто не выбирал: Keenetic — движок выключен (mode не black/white),
# OpenWrt — файла режима до установки не было. Кто сам выбрал чёрный — не трогаем. Один раз: метка
# .belyj-po-umolchaniyu, повторная установка решение человека не перебивает.
# БЕЗ ОКНА ОТКАТА (07.10.2026, владелец). Оставляем только когда режим назван движком и туннель отвечает;
# иначе — снимаем сами и говорим, как включить в панели.
belyj_tunnel_zhiv() {
	_bt_i=0
	while [ "$_bt_i" -lt 12 ]; do
		{ ping -c 1 -W 3 10.77.77.1 >/dev/null 2>&1 || ping -c 1 -W 3 10.78.77.1 >/dev/null 2>&1; } && return 0
		sleep 2; _bt_i=$((_bt_i + 1))
	done
	return 1
}
# chernyj_po_umolchaniyu — 10.10.2026, владелец: после установки маршрутизация включена, режим ЧЁРНЫЙ: через туннель идёт только
# список («Свои маршруты»: заливка по умолчанию + весь Telegram, они уже добавлены выше). Один раз на роутер: метка
# .chernyj-po-umolchaniyu; кто уже выбрал режим сам (black/white) — не трогаем. Без окна отката, как у белого: оставляем,
# только когда движок назвал режим и туннель отвечает; иначе снимаем сами и говорим, как включить в панели.
chernyj_po_umolchaniyu() {
	[ "${QWDTT_CHERNYJ:-1}" = 1 ] || return 0
	# На базовом белого нет — просьба о белом не должна оставить роутер и без чёрного (16.10.2026).
	[ "${QWDTT_BELYJ:-0}" = 1 ] && [ "${TIER:-}" != basic ] && return 0
	_cp_metka="$CONF_DIR/.chernyj-po-umolchaniyu"
	[ -f "$_cp_metka" ] && return 0
	_cp_sovet="включить можно в панели: «Свои маршруты» → переключатель справа"
	if [ "${PLATFORM:-}" = "openwrt" ]; then
		_cp_m="$INSTALL_DIR/meridian-mode"
		[ -x "$_cp_m" ] || return 0
		if [ "${OWRT_REZHIM_BYL:-0}" = 1 ]; then : > "$_cp_metka" 2>/dev/null; return 0; fi
		_cp_tek=$(run_limited 20 "$_cp_m" status --machine 2>/dev/null | awk '{for(i=1;i<=NF;i++) if($i ~ /^mode=/){sub(/^mode=/,"",$i); print $i; exit}}')
		case "$_cp_tek" in black|white) : > "$_cp_metka" 2>/dev/null; return 0 ;; esac
		etap "Включаю маршрутизацию: через туннель идут Telegram и ваш список"
		if ! belyj_tunnel_zhiv; then
			say "ВНИМАНИЕ: маршрутизация не включена — туннель ещё не поднялся; $_cp_sovet"
			return 0
		fi
		if run_limited 60 "$_cp_m" black >> "$QWDTT_INSTALL_LOG" 2>&1 && belyj_tunnel_zhiv; then
			: > "$_cp_metka" 2>/dev/null
			etap "Маршрутизация включена: через туннель идут Telegram и список «Свои маршруты»"
		else
			say "ВНИМАНИЕ: маршрутизация не включилась (подробности в журнале установки); $_cp_sovet"
		fi
		return 0
	fi
	_cp_r="$INSTALL_DIR/meridian-route"
	[ -x "$_cp_r" ] || return 0
	_cp_tek=$(run_limited 30 "$_cp_r" status 2>/dev/null | awk '{for(i=1;i<=NF;i++) if($i ~ /^mode=/){sub(/^mode=/,"",$i); print $i; exit}}')
	case "$_cp_tek" in black|white) : > "$_cp_metka" 2>/dev/null; return 0 ;; esac
	etap "Включаю маршрутизацию: через туннель идут Telegram и ваш список"
	if ! belyj_tunnel_zhiv; then
		# 17.10.2026 (клиент 2: туннель на чистой установке поднялся минут через 20, «Свои маршруты» остались выключены,
		# человек жал рычажок вслепую). Не сдаёмся: метка .chernyj-otlozhen — сторож (раз в 5 мин, только при живом
		# туннеле) включит чёрный режим сам, один раз. Режим, выбранный человеком до того, сторож не перебивает.
		: > "$CONF_DIR/.chernyj-otlozhen" 2>/dev/null || true
		say "маршрутизация включится сама, когда туннель поднимется (проверка раз в 5 минут); или вручную: $_cp_sovet"
		return 0
	fi
	if ! run_limited 120 "$_cp_r" on --confirm 0 >> "$QWDTT_INSTALL_LOG" 2>&1 || ! belyj_tunnel_zhiv \
		|| ! run_limited 60 "$_cp_r" confirm >> "$QWDTT_INSTALL_LOG" 2>&1; then
		run_limited 60 "$_cp_r" off >> "$QWDTT_INSTALL_LOG" 2>&1
		say "ВНИМАНИЕ: маршрутизация не включилась (подробности в журнале установки); $_cp_sovet"
		return 0
	fi
	: > "$_cp_metka" 2>/dev/null
	etap "Маршрутизация включена: через туннель идут Telegram и список «Свои маршруты»"
	return 0
}
belyj_po_umolchaniyu() {
	[ "${QWDTT_BELYJ:-0}" = 1 ] || return 0
	if [ "${TIER:-}" = basic ]; then
		say "Белый режим не включаю: на тарифе «Базовый» его нет (только чёрный режим со списком)"
		return 0
	fi
	_bp_metka="$CONF_DIR/.belyj-po-umolchaniyu"
	[ -f "$_bp_metka" ] && return 0
	_bp_sovet="включить можно в панели: «Свои маршруты» → Белый"
	if [ "${PLATFORM:-}" = "openwrt" ]; then
		_bp_m="$INSTALL_DIR/meridian-mode"
		[ -x "$_bp_m" ] || return 0
		if [ "${OWRT_REZHIM_BYL:-0}" = 1 ]; then : > "$_bp_metka" 2>/dev/null; return 0; fi
		_bp_tek=$(run_limited 20 "$_bp_m" status --machine 2>/dev/null | awk '{for(i=1;i<=NF;i++) if($i ~ /^mode=/){sub(/^mode=/,"",$i); print $i; exit}}')
		[ "$_bp_tek" = "white" ] && { : > "$_bp_metka" 2>/dev/null; return 0; }
		etap "Включаю белый режим: через туннель всё, кроме российских сайтов"
		if ! belyj_tunnel_zhiv; then
			say "ВНИМАНИЕ: белый режим не включён — туннель ещё не поднялся; $_bp_sovet"
			return 0
		fi
		if ! run_limited 60 "$_bp_m" white >> "$QWDTT_INSTALL_LOG" 2>&1; then
			say "ВНИМАНИЕ: белый режим не включился (подробности в журнале установки); $_bp_sovet"
			run_limited 30 "$_bp_m" black >> "$QWDTT_INSTALL_LOG" 2>&1
			return 0
		fi
		sleep 3
		_bp_tek=$(run_limited 20 "$_bp_m" status --machine 2>/dev/null | awk '{for(i=1;i<=NF;i++) if($i ~ /^mode=/){sub(/^mode=/,"",$i); print $i; exit}}')
		if [ "$_bp_tek" = "white" ] && belyj_tunnel_zhiv; then
			: > "$_bp_metka" 2>/dev/null
			etap "Белый режим включён: зарубежное — через туннель, российское — напрямую"
		else
			run_limited 30 "$_bp_m" black >> "$QWDTT_INSTALL_LOG" 2>&1
			say "ВНИМАНИЕ: белый режим снят — после включения туннель не ответил; $_bp_sovet"
		fi
		return 0
	fi
	_bp_r="$INSTALL_DIR/meridian-route"
	[ -x "$_bp_r" ] || return 0
	_bp_tek=$(run_limited 30 "$_bp_r" status 2>/dev/null | awk '{for(i=1;i<=NF;i++) if($i ~ /^mode=/){sub(/^mode=/,"",$i); print $i; exit}}')
	case "$_bp_tek" in
		white) : > "$_bp_metka" 2>/dev/null; return 0 ;;
		black) : > "$_bp_metka" 2>/dev/null; return 0 ;;
	esac
	etap "Включаю маршрутизацию и белый режим: через туннель всё, кроме российских сайтов"
	if ! belyj_tunnel_zhiv; then
		say "ВНИМАНИЕ: маршрутизация не включена — туннель ещё не поднялся; $_bp_sovet"
		return 0
	fi
	# Белый строится поверх подтверждённого чёрного (white_home_vorota).
	if ! run_limited 120 "$_bp_r" on --confirm 0 >> "$QWDTT_INSTALL_LOG" 2>&1 || ! belyj_tunnel_zhiv \
		|| ! run_limited 60 "$_bp_r" confirm >> "$QWDTT_INSTALL_LOG" 2>&1; then
		run_limited 60 "$_bp_r" off >> "$QWDTT_INSTALL_LOG" 2>&1
		say "ВНИМАНИЕ: маршрутизация не включилась (подробности в журнале установки); $_bp_sovet"
		return 0
	fi
	run_limited 60 "$_bp_r" ru-direct on >> "$QWDTT_INSTALL_LOG" 2>&1 || say "ВНИМАНИЕ: «RU напрямую» не включилось — подробности в журнале установки"
	if ! run_limited 180 "$_bp_r" white on --confirm 0 >> "$QWDTT_INSTALL_LOG" 2>&1; then
		say "ВНИМАНИЕ: белый режим не включился (подробности в журнале установки), маршрутизация работает по списку; $_bp_sovet"
		: > "$_bp_metka" 2>/dev/null
		return 0
	fi
	sleep 3
	_bp_tek=$(run_limited 30 "$_bp_r" status 2>/dev/null | awk '{for(i=1;i<=NF;i++) if($i ~ /^mode=/){sub(/^mode=/,"",$i); print $i; exit}}')
	if [ "$_bp_tek" = "white" ] && belyj_tunnel_zhiv && run_limited 60 "$_bp_r" white confirm >> "$QWDTT_INSTALL_LOG" 2>&1; then
		: > "$_bp_metka" 2>/dev/null
		etap "Белый режим включён: зарубежное — через туннель, российское — напрямую"
	else
		run_limited 60 "$_bp_r" white off >> "$QWDTT_INSTALL_LOG" 2>&1
		: > "$_bp_metka" 2>/dev/null
		say "ВНИМАНИЕ: белый режим снят — после включения туннель не ответил; маршрутизация работает по списку; $_bp_sovet"
	fi
	return 0
}

# dublikaty_imen — дублирующие имена для того, что человек видит с «meridian» (как панель 7.04): ссылки на прежние
# файлы, только если прежнее есть, а нового нет. Автозапуски в init.d не дублируем — их запустили бы дважды.
dublikaty_imen() {
	for _dp in /opt/bin/qwdtt-ctl:/opt/bin/meridian-ctl /opt/var/log/qwdtt.log:/opt/var/log/meridian.log /opt/var/log/qwdtt-probe.log:/opt/var/log/meridian-probe.log /opt/etc/qwdtt:/opt/etc/meridian /etc/qwdtt:/etc/meridian; do
		_db="${_dp%%:*}"; _dn="${_dp#*:}"
		[ -e "$_db" ] && [ ! -e "$_dn" ] && [ ! -L "$_dn" ] && ln -s "$_db" "$_dn" 2>/dev/null
	done
	if [ -x /etc/init.d/qwdtt ] && [ ! -e /usr/bin/meridian-ctl ]; then
		cat > /usr/bin/meridian-ctl <<'MCTL'
#!/bin/sh
# meridian-ctl (OpenWrt) — дублирующее имя для управления клиентом Meridian.
case "$1" in
	start|stop|restart|status) exec /etc/init.d/qwdtt "$1" ;;
	log) logread -e qwdtt | tail -${2:-40} ;;
	*) echo "использование: meridian-ctl {start|stop|restart|status|log}" ;;
esac
MCTL
		chmod 755 /usr/bin/meridian-ctl
	fi
	return 0
}

# Стандарт владельца: экспорт HERO 10.11.2026; только новые установки.
hero_seed() {
 if [ "${HERO_SEED_INTERRUPTED:-0}" = 1 ]; then
  say "ВНИМАНИЕ: предыдущая первичная установка прервана; список маршрутов не изменён. Для диагностики пришлите журнал установки и данные поддержки."
  return 1
 fi
 [ "$HERO_SEED_FRESH" = 1 ] || { say "Маршруты: сохранены существующие настройки"; return 0; }
 _hs_bin="${QWDTT_DNS_BIN:-$INSTALL_DIR/meridian-dns}"
 _hs_conf="${QWDTT_DNS_CONF:-$CONF_DIR/meridian-dns.yaml}"
 _hs_groups="$(dirname "$_hs_conf")/meridian-gruppy.json"
 [ -x "$_hs_bin" ] && [ -f "$_hs_conf" ] || { say "ВНИМАНИЕ: стандартный список не установлен: DNS или файл групп недоступен"; return 1; }
 _hs_backup="${_hs_conf}.hero-seed-backup.$$"
 cp -p "$_hs_conf" "$_hs_backup" || return 1
 _hs_stage="${_hs_conf}.hero-seed-stage.$$"
 cp -p "$_hs_conf" "$_hs_stage" || return 1
 _hs_added_ips=""
 _hs_committed=0
 _hs_ok=1
 for _hs_d in console.anthropic.com aistudio.google.com suno-data-uploads.s3.amazonaws.com auth0.openai.com auth.openai.com bard.google.com cdn.oaistatic.com livekit.cloud deepmind.google anthropic.com oaiusercontent.com platform.claude.com gemini.google.com openai.com makersuite.google.com googleusercontent.com geminiweb-pa.clients6.google.com oaistatic.com docs.anthropic.com support.claude.com statsigapi.net chatgpt.com generativelanguage.googleapis.com claudeusercontent.com claude.com deepmind.com claude.ai telegram.me tutamail.com patreon.com canva.com web.whatsapp.com tuta.com t.me binance.com payoneer.com app.cyberyozh.com sonarworks.com featuregates.org my.amnezia.host meridianvpn.org; do
  "$_hs_bin" -config "$_hs_stage" domains add "$_hs_d" --group "Свои маршруты" --create </dev/null >>"$QWDTT_INSTALL_LOG" 2>&1 && _hs_rc=0 || _hs_rc=$?
  case "$_hs_rc" in 0|3) ;; *) _hs_ok=0; break ;; esac
 done
 if [ "$_hs_ok" = 1 ]; then
  for _hs_ip in 8.6.112.5 8.47.69.5; do
   if [ "$PLATFORM" = openwrt ]; then
    "$_hs_bin" -config "$_hs_stage" domains add "$_hs_ip" --group "Свои маршруты" --create </dev/null >>"$QWDTT_INSTALL_LOG" 2>&1 && _hs_rc=0 || _hs_rc=$?
    case "$_hs_rc" in 0|3) ;; *) _hs_ok=0; break ;; esac
   else
    [ -x "$INSTALL_DIR/meridian-route" ] || { _hs_ok=0; break; }
    if "$INSTALL_DIR/meridian-route" list show </dev/null 2>/dev/null | grep -Fxq "$_hs_ip"; then continue; fi
    "$INSTALL_DIR/meridian-route" list add "$_hs_ip" </dev/null >>"$QWDTT_INSTALL_LOG" 2>&1 || :
    _hs_added_ips="$_hs_added_ips $_hs_ip"
    if ! "$INSTALL_DIR/meridian-route" list show </dev/null 2>/dev/null | grep -Fxq "$_hs_ip"; then _hs_ok=0; break; fi
   fi
  done
 fi
 if [ "$_hs_ok" = 1 ]; then
  if [ "$PLATFORM" = openwrt ]; then
   if ! cat > "${_hs_groups}.tmp.$$" <<'HERO_OPENWRT_JSON'
{"v":1,"black":{"groups":[{"id":"hero0","name":"Нейронки","color":"blue"},{"id":"hero1","name":"Соцсети","color":"green"},{"id":"hero2","name":"Переводы","color":"amber"},{"id":"hero3","name":"Серверы","color":"pink"}],"map":{"console.anthropic.com":"hero0","aistudio.google.com":"hero0","suno-data-uploads.s3.amazonaws.com":"hero0","auth0.openai.com":"hero0","auth.openai.com":"hero0","bard.google.com":"hero0","cdn.oaistatic.com":"hero0","livekit.cloud":"hero0","deepmind.google":"hero0","anthropic.com":"hero0","oaiusercontent.com":"hero0","platform.claude.com":"hero0","gemini.google.com":"hero0","openai.com":"hero0","makersuite.google.com":"hero0","googleusercontent.com":"hero0","geminiweb-pa.clients6.google.com":"hero0","oaistatic.com":"hero0","docs.anthropic.com":"hero0","support.claude.com":"hero0","statsigapi.net":"hero0","chatgpt.com":"hero0","generativelanguage.googleapis.com":"hero0","claudeusercontent.com":"hero0","claude.com":"hero0","deepmind.com":"hero0","claude.ai":"hero0","telegram.me":"hero1","tutamail.com":"hero1","patreon.com":"hero1","canva.com":"hero1","web.whatsapp.com":"hero1","tuta.com":"hero1","t.me":"hero1","binance.com":"hero2","payoneer.com":"hero2","app.cyberyozh.com":"hero2","sonarworks.com":"hero3","featuregates.org":"hero3","my.amnezia.host":"hero3","meridianvpn.org":"hero3","8.6.112.5/32":"hero0","8.47.69.5/32":"hero0"},"parked":{}},"white":{"groups":[],"map":{},"parked":{}}}
HERO_OPENWRT_JSON
   then _hs_ok=0; fi
  else
   if ! cat > "${_hs_groups}.tmp.$$" <<'HERO_ENTWARE_JSON'
{"v":1,"black":{"groups":[{"id":"hero0","name":"Нейронки","color":"blue"},{"id":"hero1","name":"Соцсети","color":"green"},{"id":"hero2","name":"Переводы","color":"amber"},{"id":"hero3","name":"Серверы","color":"pink"}],"map":{"8.6.112.5":"hero0","8.47.69.5":"hero0","console.anthropic.com":"hero0","aistudio.google.com":"hero0","suno-data-uploads.s3.amazonaws.com":"hero0","auth0.openai.com":"hero0","auth.openai.com":"hero0","bard.google.com":"hero0","cdn.oaistatic.com":"hero0","livekit.cloud":"hero0","deepmind.google":"hero0","anthropic.com":"hero0","oaiusercontent.com":"hero0","platform.claude.com":"hero0","gemini.google.com":"hero0","openai.com":"hero0","makersuite.google.com":"hero0","googleusercontent.com":"hero0","geminiweb-pa.clients6.google.com":"hero0","oaistatic.com":"hero0","docs.anthropic.com":"hero0","support.claude.com":"hero0","statsigapi.net":"hero0","chatgpt.com":"hero0","generativelanguage.googleapis.com":"hero0","claudeusercontent.com":"hero0","claude.com":"hero0","deepmind.com":"hero0","claude.ai":"hero0","telegram.me":"hero1","tutamail.com":"hero1","patreon.com":"hero1","canva.com":"hero1","web.whatsapp.com":"hero1","tuta.com":"hero1","t.me":"hero1","binance.com":"hero2","payoneer.com":"hero2","app.cyberyozh.com":"hero2","sonarworks.com":"hero3","featuregates.org":"hero3","my.amnezia.host":"hero3","meridianvpn.org":"hero3"},"parked":{}},"white":{"groups":[],"map":{},"parked":{}}}
HERO_ENTWARE_JSON
   then _hs_ok=0; fi
  fi
  # Не переписываем группировку, которую пользователь успел изменить.
  if [ "$_hs_ok" = 1 ] && [ -e "$_hs_groups" ] && ! cmp -s "${_hs_groups}.tmp.$$" "$_hs_groups"; then _hs_ok=0; fi
  if [ "$_hs_ok" = 1 ] && ! cmp -s "$_hs_conf" "$_hs_backup"; then _hs_ok=0; fi
  if [ "$_hs_ok" = 1 ]; then cp -p "$_hs_stage" "${_hs_stage}.committed" || _hs_ok=0; fi
  if [ "$_hs_ok" = 1 ]; then
   if mv "$_hs_stage" "$_hs_conf"; then _hs_committed=1; else _hs_ok=0; fi
  fi
  if [ "$_hs_ok" = 1 ]; then mv "${_hs_groups}.tmp.$$" "$_hs_groups" || _hs_ok=0; fi
 fi
 if [ "$_hs_ok" != 1 ]; then
  if [ "$_hs_committed" = 1 ]; then
   if cmp -s "$_hs_conf" "${_hs_stage}.committed"; then
    cp -p "$_hs_backup" "$_hs_conf" || say "ВНИМАНИЕ: не удалось восстановить конфигурацию DNS"
   else
    say "ВНИМАНИЕ: конфигурация DNS изменилась во время установки, не восстанавливаем поверх неё"
   fi
  fi
  for _hs_ip in $_hs_added_ips; do "$INSTALL_DIR/meridian-route" list del "$_hs_ip" </dev/null >>"$QWDTT_INSTALL_LOG" 2>&1 || :; done
  rm -f "${_hs_groups}.tmp.$$" "$_hs_backup" "$_hs_stage" "${_hs_stage}.committed"
  say "ВНИМАНИЕ: стандартный список HERO не установлен; проверьте журнал"
  return 1
 fi
 rm -f "$_hs_backup" "${_hs_stage}.committed"
 : > "$(dirname "$_hs_conf")/.spisok-po-umolchaniyu"
 : > "$CONF_DIR/.telegram-po-umolchaniyu"
 rm -f "$CONF_DIR/.hero-seed-pending"
 say "Стандартный список HERO: 43 записи, 4 группы"
 return 0
}

zalit_spisok_po_umolchaniyu() {
	if [ "${PLATFORM:-}" = "openwrt" ]; then
		_z_bin="${QWDTT_DNS_BIN:-$INSTALL_DIR/meridian-dns}"; _z_conf="${QWDTT_DNS_CONF:-$CONF_DIR/meridian-dns.yaml}"
	else
		_z_bin="${QWDTT_DNS_BIN:-/opt/bin/meridian-dns}"; _z_conf="${QWDTT_DNS_CONF:-/opt/etc/qwdtt/meridian-dns.yaml}"
	fi
	[ -x "$_z_bin" ] && [ -f "$_z_conf" ] || { say "ВНИМАНИЕ: сервера DNS нет — список «Свои маршруты» по умолчанию не залит (доустановить DNS: см. выше)"; return 0; }
	_z_metka="$(dirname "$_z_conf")/.spisok-po-umolchaniyu"
	[ -f "$_z_metka" ] && return 0
	_z_est=$("$_z_bin" -config "$_z_conf" domains show --group "Свои маршруты" < /dev/null 2>/dev/null | grep -c 'id=' || true)
	if [ "${_z_est:-0}" -gt 0 ]; then
		: > "$_z_metka" 2>/dev/null || true
		return 0
	fi
	_z_ok=0; _z_vsego=0
	for _z_d in $SPISOK_PO_UMOLCHANIYU; do
		_z_vsego=$((_z_vsego + 1))
		# 17.10.2026: код возврата снимаем так, чтобы set -e его не увидел. meridian-dns отвечает 3 на «уже есть» —
		# это успех; голая строка с таким кодом убивала установку молча (клиент на OpenWrt 24.10.4, трассировка sh -x).
		"$_z_bin" -config "$_z_conf" domains add "$_z_d" --group "Свои маршруты" --create < /dev/null > /dev/null 2>&1 && _z_rc=0 || _z_rc=$?
		case "$_z_rc" in 0|3) _z_ok=$((_z_ok + 1)) ;; esac
	done
	say "список «Свои маршруты» по умолчанию: залито $_z_ok из $_z_vsego"
	[ "$_z_ok" -gt 0 ] && { : > "$_z_metka" 2>/dev/null || true; }
	return 0
}

# telegram_po_umolchaniyu — Telegram в «Свои маршруты» сразу после установки. Один раз на роутер (метка), потом решение человека
# не перебиваем. Домены — через сервер DNS обеих платформ; подсети — через движок на Keenetic (`meridian-route list add`) и через
# сервер DNS на OpenWrt (там движка списка нет). QWDTT_BEZ_TELEGRAM=1 — не добавлять (у владельца на HERO свой прокси).
TELEGRAM_DOMENY="telegram.org telegram.me t.me telegra.ph telesco.pe tg.dev tx.me telegram.dog telegram.space cdn-telegram.org telegram-cdn.org tdesktop.com graph.org"
TELEGRAM_SETI="91.108.4.0/22 91.108.8.0/22 91.108.12.0/22 91.108.16.0/22 91.108.20.0/22 91.108.56.0/22 91.105.192.0/23 149.154.160.0/20 185.76.151.0/24 95.161.64.0/20"
telegram_po_umolchaniyu() {
	[ "${QWDTT_BEZ_TELEGRAM:-0}" = 1 ] && return 0
	if [ "${PLATFORM:-}" = "openwrt" ]; then
		_t_bin="${QWDTT_DNS_BIN:-$INSTALL_DIR/meridian-dns}"; _t_conf="${QWDTT_DNS_CONF:-$CONF_DIR/meridian-dns.yaml}"
	else
		_t_bin="${QWDTT_DNS_BIN:-/opt/bin/meridian-dns}"; _t_conf="${QWDTT_DNS_CONF:-/opt/etc/qwdtt/meridian-dns.yaml}"
	fi
	# 17.10.2026 (клиент 2: после чистой установки в списке движка 0 записей, «Свои маршруты» не включались). Раньше
	# без сервера DNS функция выходила целиком — и подсети Telegram, которым сервер DNS на Keenetic не нужен (их ведёт
	# движок), тоже не добавлялись; вывод уходил в /dev/null. Теперь подсети — независимо от DNS, отказы — в журнал.
	_t_dns=0; [ -x "$_t_bin" ] && [ -f "$_t_conf" ] && _t_dns=1
	[ "$_t_dns" = 1 ] || [ "${PLATFORM:-}" != "openwrt" ] || return 0
	_t_metka="${CONF_DIR:-$(dirname "$_t_conf")}/.telegram-po-umolchaniyu"
	[ -f "$_t_metka" ] && return 0
	_t_d=0; _t_s=0
	[ "$_t_dns" = 1 ] && for _t_x in $TELEGRAM_DOMENY; do
		"$_t_bin" -config "$_t_conf" domains add "$_t_x" --group "Свои маршруты" --create < /dev/null >> "$QWDTT_INSTALL_LOG" 2>&1 && _t_rc=0 || _t_rc=$?
		case "$_t_rc" in 0|3) _t_d=$((_t_d + 1)) ;; esac
	done
	for _t_x in $TELEGRAM_SETI; do
		if [ "${PLATFORM:-}" = "openwrt" ]; then
			"$_t_bin" -config "$_t_conf" domains add "$_t_x" --group "Свои маршруты" --create < /dev/null >> "$QWDTT_INSTALL_LOG" 2>&1 && _t_rc=0 || _t_rc=$?
			case "$_t_rc" in 0|3) _t_s=$((_t_s + 1)) ;; esac
		elif [ -x "$INSTALL_DIR/meridian-route" ]; then
			# Успех — ПО САМОМУ СПИСКУ, не по коду: движок 1.106 при mode=off печатает «добавлено» и выходит с кодом 1
			# (клиент 2, 17.10.2026; Кот 1 знает) — по коду подсети не засчитывались никогда.
			_t_o=$("$INSTALL_DIR/meridian-route" list add "$_t_x" < /dev/null 2>&1) || true
			if "$INSTALL_DIR/meridian-route" list show < /dev/null 2>/dev/null | grep -qx "$_t_x"; then
				_t_s=$((_t_s + 1))
			else
				printf '[telegram] list add %s не попал в список: %s\n' "$_t_x" "$_t_o" >> "$QWDTT_INSTALL_LOG" 2>/dev/null || true
			fi
		fi
	done
	[ "$_t_dns" = 1 ] || say "ВНИМАНИЕ: сервера DNS нет — домены Telegram не добавлены, только подсети"
	say "Telegram в «Свои маршруты»: доменов $_t_d, подсетей $_t_s"
	[ $((_t_d + _t_s)) -gt 0 ] && { : > "$_t_metka" 2>/dev/null || true; }
	return 0
}

# owrt_luci_stranica — пункт «Меридиан» в LuCI (Службы → Меридиан), 01.10.2026.
# Владелец: «в службах openwrt панели нашего меридиан все еще нет, работа не доделана».
# Раньше страница ставилась только пакетом luci-app-meridian из opkg-фида, а opkg на
# 24.10 проверяет подпись, и у фида её нет — страница не появлялась НИКОГДА. Теперь три
# маленьких файла (меню, права, страница с рамкой на панель :8090, ~2 КБ) лежат прямо
# в установщике: ни фида, ни подписи, ни сети не нужно. Идемпотентно: что уже стоит
# теми же байтами — не трогаем. Каждый файл — через .new + mv; сбой на любом шаге
# убирает поставленное этим вызовом. LuCI не стоит — молча без страницы (панель :8090
# работает сама).
owrt_luci_stranica() {
	[ "${PLATFORM:-}" = "openwrt" ] || return 0
	_l_menu="${QWDTT_LUCI_MENU_DIR:-/usr/share/luci/menu.d}"
	_l_acl="${QWDTT_LUCI_ACL_DIR:-/usr/share/rpcd/acl.d}"
	_l_view="${QWDTT_LUCI_VIEW_DIR:-/www/luci-static/resources/view/meridian}"
	_l_tmp="${QWDTT_LUCI_TMP:-/tmp}"
	_l_rpcd="${QWDTT_RPCD_INIT:-/etc/init.d/rpcd}"
	if [ ! -d "$_l_menu" ] || [ ! -d "$_l_acl" ]; then
		say "LuCI на роутере не найден — страницы «Меридиан» в разделе «Службы» не будет (панель работает отдельно: http://адрес-роутера:8090)"
		return 0
	fi
	_l_est=$(df -Pk "$(dirname "$_l_view")" 2>/dev/null | awk 'NR==2{print $4}')
	case "$_l_est" in
		''|*[!0-9]*) say "ВНИМАНИЕ: место под страницу LuCI не прочиталось — страницу не ставлю"; return 0 ;;
	esac
	if [ "$_l_est" -lt 1024 ]; then
		say "ВНИМАНИЕ: под страницу LuCI свободно меньше 1 МБ (${_l_est} КБ) — не ставлю"
		return 0
	fi
	mkdir -p "$_l_view" 2>/dev/null || { say "ВНИМАНИЕ: не создать $_l_view — страницу LuCI не ставлю"; return 0; }
	_l_put=""; _l_new=0; _l_bad=0
	for _l_f in menu acl view; do
		case "$_l_f" in
			menu) _l_dst="$_l_menu/luci-app-meridian.json" ;;
			acl)  _l_dst="$_l_acl/luci-app-meridian.json" ;;
			view) _l_dst="$_l_view/panel.js" ;;
		esac
		owrt_luci_soderzhimoe "$_l_f" > "$_l_dst.new" 2>/dev/null || { rm -f "$_l_dst.new"; _l_bad=1; break; }
		if [ -f "$_l_dst" ] && cmp -s "$_l_dst" "$_l_dst.new"; then
			rm -f "$_l_dst.new"
			continue
		fi
		chmod 644 "$_l_dst.new" 2>/dev/null
		if mv -f "$_l_dst.new" "$_l_dst" 2>/dev/null; then
			_l_put="$_l_put $_l_dst"; _l_new=1
		else
			rm -f "$_l_dst.new"; _l_bad=1; break
		fi
	done
	if [ "$_l_bad" = 1 ]; then
		for _l_d in $_l_put; do rm -f "$_l_d"; done
		say "ВНИМАНИЕ: страница LuCI не поставилась (запись не удалась) — поставленное убрано, панель :8090 работает отдельно"
		return 0
	fi
	if [ "$_l_new" = 0 ]; then
		say "страница «Меридиан» в LuCI уже стоит"
		LUCI_STRANICA=1
		return 0
	fi
	rm -f "$_l_tmp"/luci-indexcache* 2>/dev/null
	rm -rf "$_l_tmp"/luci-modulecache 2>/dev/null
	[ -x "$_l_rpcd" ] && "$_l_rpcd" reload >/dev/null 2>&1
	# Автовыход (владелец 01.10.2026: «пункт должен явно отображаться у всех
	# установивших, тогда делай автовыход и автовход после установки»). Открытая
	# вкладка LuCI держит меню, загруженное ДО установки; сброс входов возвращает её
	# на экран входа, и меню читается заново. Автовход с роутера сделать нельзя: вход
	# делает браузер (у root без пароля это одно нажатие). Нулевую сессию не трогаем.
	_l_ubus="${QWDTT_UBUS:-ubus}"
	if command -v "$_l_ubus" >/dev/null 2>&1; then
		_l_n=0
		for _l_sid in $("$_l_ubus" call session list 2>/dev/null | grep -oE 'ubus_rpc_session": *"[0-9a-f]{32}' | grep -oE '[0-9a-f]{32}'); do
			case "$_l_sid" in 00000000000000000000000000000000) continue ;; esac
			"$_l_ubus" call session destroy '{"ubus_rpc_session":"'"$_l_sid"'"}' >/dev/null 2>&1 && _l_n=$((_l_n + 1))
		done
		[ "$_l_n" -gt 0 ] && say "открытые входы в LuCI сброшены ($_l_n): обнови страницу и войди снова — пункт Службы → Меридиан появится в меню"
	fi
	say "страница «Меридиан» поставлена в LuCI: Службы → Меридиан"
	LUCI_STRANICA=1
	return 0
}

owrt_luci_soderzhimoe() {
	case "$1" in
		menu) cat <<'MERIDIAN_LUCI_EOF'
{
	"admin/services/meridian": {
		"title": "Меридиан",
		"order": 60,
		"action": {
			"type": "view",
			"path": "meridian/panel"
		},
		"depends": {
			"acl": [ "luci-app-meridian" ]
		}
	}
}
MERIDIAN_LUCI_EOF
		;;
		acl) cat <<'MERIDIAN_LUCI_EOF'
{
	"luci-app-meridian": {
		"description": "Доступ к пункту меню Меридиан",
		"read": {
			"file": {
				"/www/luci-static/resources/view/meridian/panel.js": [ "read" ]
			}
		},
		"write": {}
	}
}
MERIDIAN_LUCI_EOF
		;;
		view) cat <<'MERIDIAN_LUCI_EOF'
'use strict';
'require view';

// ПОДГОНКА ВЫСОТЫ ПОД ОКНО: раньше высота рамки была фиксированной (min-height:
// 600px) и не менялась при изменении окна — если панель внутри была выше, LuCI
// добавляла СВОЮ прокрутку страницы поверх прокрутки самой панели, то есть две
// полосы сразу. Высота теперь считается от фактического положения рамки на
// экране (getBoundingClientRect().top) до низа окна, и пересчитывается при
// каждом изменении размера окна — так у страницы своей прокрутки не остаётся,
// и прокручивается только сама панель внутри рамки, если ей не хватило места.
return view.extend({
	render: function () {
		var frame = E('iframe', {
			src: 'http://' + window.location.hostname + ':8090/',
			style: 'width: 100%; display: block; border: none;'
		});

		function fit() {
			var top = frame.getBoundingClientRect().top;
			var h = window.innerHeight - top - 16;
			frame.style.height = Math.max(h, 300) + 'px';
		}

		window.addEventListener('resize', fit);
		// высота окна известна сразу, а положение рамки — только после того как
		// она встанет в разметку; requestAnimationFrame ждёт этого кадра.
		requestAnimationFrame(fit);

		return frame;
	},
	handleSaveApply: null,
	handleSave: null,
	handleReset: null
});
MERIDIAN_LUCI_EOF
		;;
		*) return 1 ;;
	esac
}

# owrt_dhcp_bystro — Кот 1, 01.10.2026 (замер на Xiaomi AX3000T): каждая правка
# доменов перезапускает dnsmasq, а его старт 3,2 с, из них 2,4 с — dhcp_check
# (udhcpc ищет в LAN другой DHCP-сервер). С dhcp.lan.force=1 проверки нет:
# restart 0,45 с, domains add/del ~1,2 с вместо 4–7 с, провал DNS ~0,5 с вместо ~3 с.
# СТАВИМ ТОЛЬКО если роутер сам раздаёт DHCP в LAN (ignore не 1, dhcpv4 не disabled):
# на роутере-точке доступа force включил бы второй DHCP-сервер в чужой сети.
# Уже задано человеком (0 или 1) — не трогаем. Откат: uci delete dhcp.lan.force; uci commit dhcp
owrt_dhcp_bystro() {
	[ "${PLATFORM:-}" = "openwrt" ] || return 0
	command -v uci >/dev/null 2>&1 || return 0
	[ "$(uci -q get dhcp.lan 2>/dev/null)" = "dhcp" ] || return 0
	if [ "$(uci -q get dhcp.lan.ignore 2>/dev/null)" = "1" ] || [ "$(uci -q get dhcp.lan.dhcpv4 2>/dev/null)" = "disabled" ]; then
		say "DHCP в LAN раздаёт не этот роутер — проверку чужого DHCP не отключаю"
		return 0
	fi
	[ -n "$(uci -q get dhcp.lan.force 2>/dev/null)" ] && return 0
	if uci set dhcp.lan.force=1 2>/dev/null && uci commit dhcp 2>/dev/null; then
		: > "$CONF_DIR/.dhcp-force-postavil" 2>/dev/null || true
		say "dnsmasq: проверка чужого DHCP снята (dhcp.lan.force=1) — правки доменов быстрее в 4–5 раз"
		say "  откат: uci delete dhcp.lan.force; uci commit dhcp; /etc/init.d/dnsmasq restart"
	else
		say "ВНИМАНИЕ: dhcp.lan.force не записался — правки доменов останутся медленными (4–7 с)"
	fi
	return 0
}

# owrt_perezapusk — порядок Кота 1 (27.09.2026). Экран и запрет утечки —
# обязательны: без них откатываем всё. Клиент — последним, с окном 180 с.
owrt_perezapusk() {
	[ "${PLATFORM:-}" = "openwrt" ] || return 0
	say "=== Перезапуск служб OpenWrt и проверка ==="
	"$INITD_OPENWRT_DIR/meridian-nft" restart >/dev/null 2>&1 || true
	"$INITD_OPENWRT_DIR/meridian-route-min" restart >/dev/null 2>&1 || true
	sleep 1
	if command -v nft >/dev/null 2>&1; then
		_r_pol=$(owrt_pol)
		[ "$_r_pol" = "2" ] || die "запрет утечки после перезапуска $_r_pol из 2 — возвращаю прежнее, чтобы трафик не ушёл мимо туннеля"
		say "  запрет утечки на месте (2 из 2)"
	else
		say "  ВНИМАНИЕ: nft нет — запрет утечки НЕ проверен"
	fi
	_r_mode=$("$INSTALL_DIR/meridian-mode" status --machine 2>/dev/null | sed -n 's/^mode=//p' | head -1)
	case "$_r_mode" in
		black|white) say "  режим: $_r_mode" ;;
		*) die "meridian-mode не назвал режим («${_r_mode:-пусто}») — возвращаю прежнее" ;;
	esac
	_r_ru=$("$INSTALL_DIR/meridian-mode" status --machine 2>/dev/null | sed -n 's/^ru_direct_active=//p' | head -1)
	if [ "$_r_ru" = "yes" ]; then
		say "  RU напрямую: действует"
	elif [ -n "$_r_ru" ]; then
		say "  ВНИМАНИЕ: RU напрямую не действует — $("$INSTALL_DIR/meridian-mode" status --machine 2>/dev/null | sed -n 's/^ru_direct_pochemu=//p' | head -1)"
	fi
	if [ -x "$INITD_OPENWRT_DIR/meridian-dns" ]; then "$INITD_OPENWRT_DIR/meridian-dns" restart >/dev/null 2>&1 || true; fi
	ustanovit_antidpi_openwrt
	# 5.71: панель (отдельный процесс) — только если изменился её бинарь или её служба автозапуска
	if [ -n "${WEB_INITD:-}" ] && { [ "$(owrt_sha "$INSTALL_DIR/qwdtt-web")" != "$OWRT_WEB_SHA0" ] || [ "$(owrt_sha "$WEB_INITD")" != "$OWRT_WEBI_SHA0" ]; }; then
		"$WEB_INITD" restart >/dev/null 2>&1 || true
		say "  панель перезапущена — работает новая версия"
	fi
	# КЛИЕНТ — ПОСЛЕДНИМ. Трогает живой туннель: без ответа за 180 с
	# возвращаем прежний бинарь и даём ему подняться самому (Кот 1: по кругу
	# не перезапускать — «global lockout» у шлюза от частых попыток).
	# 5.71: перезапуск — только если изменилось то, что клиент читает при запуске (бинарь, запускатель, служба автозапуска)
	# или значения параметров в настройках. Смену КЛЮЧА перезапускает отдельный шаг в конце установки (с ожиданием и строкой
	# исхода), здесь второй раз не трогаем. Не удалось сравнить — перезапуск, как раньше.
	_r_need=0
	if [ "$KL_PREV" = 1 ]; then
		if klient_izmenilsya_faily; then _r_need=1
		elif [ "${KLYUCH_SMENEN:-0}" != 1 ] && klient_izmenilsya_parametry; then _r_need=1; fi
	fi
	if [ "$_r_need" = 1 ]; then
		"$INITD_OPENWRT_DIR/qwdtt" restart >/dev/null 2>&1 || true
		if [ "$OWRT_TUN0" = 1 ]; then
			say "  клиент перезапущен — жду туннель до 180 с"
			_r_i=0
			while [ "$_r_i" -lt 36 ]; do
				owrt_tunnel && break
				_r_i=$((_r_i + 1)); sleep 5
			done
			if owrt_tunnel; then
				say "  туннель поднялся с новым клиентом"
			else
				_r_bak="$OWRT_PREV_DIR/$(echo "$BIN_PATH" | tr '/' '_').prev"
				say "  !!! за 180 с туннель не поднялся — возвращаю прежний клиент"
				if [ -f "$_r_bak" ] && mv -f "$_r_bak" "$BIN_PATH"; then
					"$INITD_OPENWRT_DIR/qwdtt" restart >/dev/null 2>&1 || true
					OWRT_UNDO=$(echo "$OWRT_UNDO" | tr ' ' '\n' | grep -v "^$BIN_PATH|" | tr '\n' ' ')
					say "  прежний клиент на месте; он поднимет туннель сам, по кругу не перезапускаю"
				else
					say "  !!! копии прежнего клиента нет — проверь: meridian-ctl log"
				fi
			fi
		else
			say "  клиент перезапущен (туннеля до обновления не было — ждать нечего)"
		fi
	elif [ "$KL_PREV" = 1 ] && [ "$KL_ZHIV0" = 1 ] && [ "${KLYUCH_SMENEN:-0}" != 1 ]; then
		etap "$KL_NEPEREZAP_TEKST"
	fi
	# КЛИЕНТ НЕ ЗАПУЩЕН — ЗАПУСКАЕМ (авария 30.09.2026, Xiaomi AX3000T): перезапуск
	# выше делается только при ЗАМЕНЕ бинаря; на свежей установке (прежнего нет) и
	# при повторе с тем же бинарём клиент оставался не запущенным.
	if ! "$INITD_OPENWRT_DIR/qwdtt" status 2>/dev/null | grep -q running; then
		owrt_tun_obespechit || true
		if [ -c /dev/net/tun ]; then
			"$INITD_OPENWRT_DIR/qwdtt" start >/dev/null 2>&1 || true
			say "  клиент не был запущен — запускаю, жду туннель до 120 с"
			_r_i=0
			while [ "$_r_i" -lt 24 ]; do
				owrt_tunnel && break
				_r_i=$((_r_i + 1)); sleep 5
			done
			if owrt_tunnel; then
				say "  туннель поднялся"
			else
				say "  !!! за 120 с туннель не поднялся — клиент запущен; смотреть: meridian-ctl log"
			fi
		else
			say "  !!! клиент не запущен: нет /dev/net/tun (kmod-tun не встал). Поставьте: opkg install kmod-tun, затем meridian-ctl start"
		fi
	fi
	owrt_snyat_kopii
	return 0
}

# ---------- Половинного состояния быть не должно ----------
#
# 18.08.2026 установка сорвалась на скачивании init-скрипта — уже ПОСЛЕ того, как
# был записан конфиг и сгенерирован DEVICE_ID. Роутер остался в состоянии «конфиг
# есть, программы нет», и это хуже честного отказа в начале: человек считает, что
# установка прошла, а после перезагрузки у него не поднимается ничего.
#
# Теперь так: всё, что установщик СОЗДАЁТ в этом запуске, он записывает в список,
# и при любом фатальном отказе снимает созданное и говорит человеку прямым
# текстом — что сделано, что нет и что делать дальше. Уже стоявшее до нас не
# трогается никогда: в список попадает только то, чего не было.
CREATED_LIST=""
note_created() { [ -e "$1" ] || CREATED_LIST="$CREATED_LIST $1"; }

rollback_partial() {
	meridian_recover_previous
	[ -n "$CREATED_LIST" ] || return 0
	say "Снимаю то, что успел создать в этот запуск (чужое и прежнее не трогаю):"
	for _f in $CREATED_LIST; do
		[ -e "$_f" ] || continue
		rm -rf "$_f" 2>/dev/null || true
		say "  снято: $_f"
	done
	CREATED_LIST=""
}

# ПРЕРЫВАНИЕ (правило владельца 25.09.2026, после аварии HERO): Ctrl+C, TERM
# или обрыв сессии посреди установки обязаны чистить за собой ровно так же,
# как честный отказ через die() — тем же rollback_partial(), тем же списком.
# Второй сигнал во время самого отката не прерывает его на середине.
INSTALL_ZAVERSHEN=0
na_signal_install() {
	INSTALL_ZAVERSHEN=1
	trap '' INT TERM HUP
	echo "" >&2
	echo "[meridian][ПРЕРВАНО] Ctrl+C, TERM или обрыв сессии посреди установки." >&2
	owrt_vernut_vse
	rollback_partial
	echo "[meridian] Установка прервана. Проверьте состояние клиента и журнал установки." >&2
	exit 130
}
trap na_signal_install INT TERM HUP

# INSTALL_RUNNING — идёт ли НАСТОЯЩАЯ установка. При подключении режимом
# SOURCE_ONLY (прогоны, qwdtt-ctl repair) она не идёт, и отчёт «установка не
# завершена, роутер возвращён как был» был бы неправдой о состоянии роутера.
INSTALL_RUNNING=0

die() {
	INSTALL_ZAVERSHEN=1
	echo "[meridian][ОШИБКА] $(vid "$1")" >&2
	owrt_vernut_vse
	rollback_partial
	zhurnal_na_flesh
	if [ "${INSTALL_RUNNING:-0}" != 1 ]; then
		exit 1
	fi
	echo "" >&2
	echo "[meridian] === УСТАНОВКА НЕ ЗАВЕРШЕНА ===" >&2
	echo "[meridian] причина: $(vid "$1")" >&2
	[ -z "${FAIL_WHY:-}" ] || printf '%s\n' "$FAIL_WHY" | sed 's/^/[meridian]   /' >&2
	echo "[meridian] Проверьте состояние клиента и журнал установки перед повторным запуском." >&2
	if [ "${KLYUCH_OTKAZ:-0}" = 1 ]; then
		echo "[meridian] что делать:" >&2
		echo "[meridian]   1. возьмите верный ключ Премиум: он в боте @jincomputers_bot (раздел с ключами) или в письме после оплаты; вставляйте целиком;" >&2
		echo "[meridian]   2. запустите установку ещё раз той же командой и введите этот ключ;" >&2
		echo "[meridian]   3. если ключ верный, а установщик его не принимает — пришлите нам весь вывод целиком." >&2
		exit 1
	fi
	echo "[meridian] что делать:" >&2
	echo "[meridian]   1. проверь связь с раздачей прямо с этого роутера (хватит, чтобы ответил любой один адрес):" >&2
	for _hb in ${BASE_URLS_VSE:-$BASE_URLS}; do
		echo "[meridian]      wget -q -O /tmp/проба $_hb/VERSION_CLIENT; echo код=\$?" >&2
	done
	echo "[meridian]   2. если файл скачался, а установка нет — пришли нам весь вывод целиком;" >&2
	echo "[meridian]   3. если на роутере уже стоял Meridian, он остался в прежнем виде." >&2
	exit 1
}

# na_vyhod_install — 17.10.2026. Установка не имеет права умирать МОЛЧА: клиент на OpenWrt 24.10.4 получил код 3
# посреди списка «Свои маршруты» без единой строки (голая команда с «штатным» кодом под set -e), и причину нашла только
# трассировка sh -x. Любой выход с ненулевым кодом мимо die() и мимо прерывания с клавиатуры называет код и последний
# шаг, дописывает журнал на флеш и подсказывает, что делать. Откат НЕ делаем: обрыв мог случиться уже после того, как
# клиент и панель встали, и снимать рабочее хуже, чем оставить; повторный запуск доводит установку до конца
# (все шаги идемпотентны, метки «один раз» не перебивают решение человека). Ставится только в MAIN.
na_vyhod_install() {
	_nv_rc=$?
	if [ "$_nv_rc" = 0 ] || [ "${INSTALL_ZAVERSHEN:-0}" = 1 ]; then exit "$_nv_rc"; fi
	INSTALL_ZAVERSHEN=1
	meridian_recover_previous
	_nv_shag=$(vid "${POSLEDNIJ_SHAG:-до первого шага}")
	echo "[meridian][ОШИБКА] установка оборвалась неожиданно (код $_nv_rc) на шаге: $_nv_shag" >> "$QWDTT_INSTALL_LOG" 2>/dev/null || true
	zhurnal_na_flesh || true
	{
		echo ""
		echo "[meridian][ОШИБКА] установка оборвалась неожиданно (код $_nv_rc) на шаге: $_nv_shag"
		echo "[meridian] установка не завершена, но уже сделанное не откатывалось. Запустите её ещё раз той же командой — повторный запуск безопасен."
		echo "[meridian] не поможет — пришлите нам весь вывод целиком и журнал установки: $QWDTT_INSTALL_LOG"
	} >&2
	exit "$_nv_rc"
}

# elf_endian — порядок байт по САМОМУ ФАЙЛУ, а не по названию системы.
#
# Пятый байт ELF-заголовка (EI_DATA): 1 — little-endian, 2 — big-endian. Это
# свойство формата, оно не зависит ни от прошивки, ни от менеджера пакетов, ни от
# того, что печатает uname. Берём любой заведомо системный бинарь.
# Список файлов-образцов и пути к описаниям системы переопределяются переменными
# ТОЛЬКО для проверок: определение архитектуры нельзя проверить установкой на живой
# роутер, а не проверять его — это как раз то, чем обернулся OpenWrt 25.
ELF_PROBES="${QWDTT_ELF_PROBES:-/bin/busybox /bin/sh /bin/ls /usr/bin/env}"

# df: ключ -P есть не в каждой сборке BusyBox, и без него команда не «печатает
# иначе», а не выполняется вовсе — проверка места молча превращается в ничто.
DF_OPT="-Pk"
df $DF_OPT / >/dev/null 2>&1 || DF_OPT="-k"
OPENWRT_RELEASE_FILE="${QWDTT_OPENWRT_RELEASE:-/etc/openwrt_release}"
OS_RELEASE_FILE="${QWDTT_OS_RELEASE:-/usr/lib/os-release}"

# Байт читается БЕЗ od: в BusyBox на Keenetic у od нет ключа -A (проверено на
# железе 18.08.2026 — «od: invalid option -- 'A'»), и вся команда падает целиком.
# Здесь это было бы особенно скверно: пустой ответ — это «unknown», то есть на
# каждом Кинетике установка отказывалась бы определять архитектуру.
# `dd` и `tr` есть в любой сборке. Значение переводится в печатный символ ещё
# внутри конвейера: подстановка команд теряет управляющие байты, и сравнивать
# «\001» в shell нечем.
#
# Если tr в какой-то сборке не поймёт восьмеричные escape-последовательности,
# результат будет не «1» и не «2» — то есть unknown и честный отказ с подсказкой,
# а не молчаливая догадка. Отказ здесь безопаснее любой эвристики.
elf_endian() {
	for probe in $ELF_PROBES; do
		[ -f "$probe" ] || continue
		b=$(dd if="$probe" bs=1 skip=5 count=1 2>/dev/null | tr '\001\002' '12')
		case "$b" in
			1) echo little; return 0 ;;
			2) echo big;    return 0 ;;
		esac
	done
	echo unknown
}

# detect_arch — ДЕФЕКТ 0: на OpenWrt 25 определение ломалось молча.
#
# В OpenWrt 25.12 менеджер пакетов сменился с opkg на apk, и `opkg
# print-architecture` перестал существовать. Единственным источником оставался
# `uname -m`, а он на MIPS печатает просто "mips" — БЕЗ порядка байт. Дальше
# ветка `*mips*` без подсказки от opkg выбирала big-endian, хотя подавляющее
# большинство домашних роутеров (MT7620, MT7621, MT7628 и родня) — mipsel.
# То есть на OpenWrt 25 роутер получал бинарь противоположной архитектуры и
# сообщение вида "Exec format error" уже ПОСЛЕ установки.
#
# Порядок источников теперь такой (первый сработавший выигрывает):
#   1. ARCH_OVERRIDE — ручное слово человека;
#   2. /etc/openwrt_release (DISTRIB_ARCH) и /usr/lib/os-release (OPENWRT_ARCH) —
#      есть на OpenWrt при ЛЮБОМ менеджере пакетов, там сразу "mipsel_24kc";
#   3. apk --print-arch (OpenWrt 25+), затем opkg print-architecture (24.10 и старше);
#   4. uname -m плюс порядок байт из ELF-заголовка системного бинаря.
# Если после всего этого для mips не удалось узнать порядок байт — ОТКАЗ с
# понятной командой, а не догадка. Догадка здесь стоит нерабочего роутера.
detect_arch() {
	PKG_ARCH=""
	SRC=""
	if [ -r "$OPENWRT_RELEASE_FILE" ]; then
		PKG_ARCH=$(sed -n "s/^DISTRIB_ARCH='\\(.*\\)'/\\1/p" "$OPENWRT_RELEASE_FILE" 2>/dev/null | head -1)
		[ -n "$PKG_ARCH" ] && SRC="$OPENWRT_RELEASE_FILE"
	fi
	if [ -z "$PKG_ARCH" ] && [ -r "$OS_RELEASE_FILE" ]; then
		PKG_ARCH=$(sed -n 's/^OPENWRT_ARCH="\(.*\)"/\1/p' "$OS_RELEASE_FILE" 2>/dev/null | head -1)
		[ -n "$PKG_ARCH" ] && SRC="$OS_RELEASE_FILE"
	fi
	if [ -z "$PKG_ARCH" ] && command -v apk >/dev/null 2>&1; then
		PKG_ARCH=$(apk --print-arch 2>/dev/null | head -1)
		[ -n "$PKG_ARCH" ] && SRC="apk"
	fi
	if [ -z "$PKG_ARCH" ] && command -v opkg >/dev/null 2>&1; then
		PKG_ARCH=$(opkg print-architecture 2>/dev/null | awk '{print $2}' | tr '\n' ' ')
		[ -n "$PKG_ARCH" ] && SRC="opkg"
	fi
	# QWDTT_UNAME_M — тот же тестовый крючок, что и пути выше: сценарий «mips без
	# менеджера пакетов» на этой машине иначе не воспроизвести, а именно он и
	# ломался на OpenWrt 25.
	MACHINE="${QWDTT_UNAME_M:-$(uname -m 2>/dev/null || echo unknown)}"
	ENDIAN=$(elf_endian)
	[ -n "$SRC" ] || SRC="uname+ELF"

	case "$PKG_ARCH $MACHINE" in
		*aarch64*|*arm64*)            ARCH="arm64" ;;
		*armv7*|*armhf*|*arm_cortex*) ARCH="armv7" ;;
		# 01.10.2026: x86 и mips64 — раньше не распознавались вовсе. Порядок важен:
		# x86_64 раньше x86, mips64 раньше общего *mips* (иначе 64-битный MIPS
		# получил бы 32-битный бинарь по порядку байт).
		*x86_64*|*amd64*)             ARCH="x86_64" ;;
		*i386*|*i486*|*i586*|*i686*|*x86*) ARCH="x86" ;;
		*mips64el*|*mips64le*)        ARCH="mips64" ;;
		*mips64*)
			# Сборка у нас только little-endian (mips64le). Большой порядок байт
			# (Octeon и подобные) не поддержан — отказ, а не бинарь не того порядка.
			case "$ENDIAN" in
				little) ARCH="mips64" ;;
				big)    die "MIPS64 с большим порядком байт (big-endian, например Octeon) не поддержан: готовая сборка только для mips64 little-endian. Железо: $PKG_ARCH $MACHINE" ;;
				*)      ARCH="" ;;
			esac ;;
		*mipsel*|*mipsle*)            ARCH="mipsle" ;;
		*mips*)
			# Порядок байт решает ФАЙЛ, а не отсутствие opkg.
			case "$ENDIAN" in
				little) ARCH="mipsle" ;;
				big)    ARCH="mips" ;;
				*)      ARCH="" ;;
			esac ;;
		*arm*)                        ARCH="armv7" ;;
		*)                            ARCH="" ;;
	esac
	[ -n "${ARCH_OVERRIDE:-}" ] && { ARCH="$ARCH_OVERRIDE"; SRC="ARCH_OVERRIDE"; }
	[ -n "$ARCH" ] || die "Не определить архитектуру: uname=$MACHINE, пакеты=«$PKG_ARCH», порядок байт=$ENDIAN. Запусти с явным указанием: ARCH_OVERRIDE=mipsle sh install.sh"
	say "Архитектура: $ARCH (источник: $SRC, uname=$MACHINE, порядок байт=$ENDIAN)"
}

# binary_runs — установленный файл ДЕЙСТВИТЕЛЬНО исполняется на этом железе?
#
# Проверка нужна ровно от того, что случилось выше: при неверно угаданной
# архитектуре файл скачивается, ложится, получает +x — и падает с "Exec format
# error" только когда его запустит init-скрипт, то есть после перезагрузки и без
# всяких объяснений человеку. Здесь мы узнаём это сразу.
binary_runs() {
	B="$1"
	# `set -e` включён, поэтому код возврата снимаем явно: неудача подстановки
	# иначе оборвала бы установку прямо здесь.
	OUT=$("$B" -такого-флага-нет 2>&1) && RC=0 || RC=$?
	case "$OUT" in
		*"Exec format error"*|*"not executable"*|*"cannot execute"*) return 1 ;;
	esac
	if [ "$RC" = 126 ] || [ "$RC" = 127 ]; then
		return 1
	fi
	return 0
}

# fetch_to_target — принести файл НА РАЗДЕЛ ЦЕЛИ и подменить атомарно.
#
# Правило 19 в CLAUDE.md, оплаченное аварией 17.08.2026: скачивать в /tmp нельзя
# (на Keenetic это оперативная память — запись падает по ENOSPC), а `mv` между
# разделами — это копирование, то есть подмена перестаёт быть атомарной.
# Прежний install.sh делал ровно это: качал в /tmp и переносил в /opt/bin, а
# панель — вообще ПРЯМО ПОВЕРХ боевого файла, так что оборванное скачивание
# оставляло роутер без панели.
#
# Аргументы: имя-в-раздаче путь-назначения минимальный-размер [elf|script]
# auto_cleanup_for_space — безопасная автоочистка места на разделе перед установкой/обновлением.
# Трогает только наш мусор (бэкапы/обрывки/ротацию логов/дубли бинарей/старые снимки конфигов),
# живые конфиги, ключи и списки маршрутов не трогает никогда.
auto_cleanup_for_space() {
	_acs_dir="$1"; _acs_need="${2:-0}"
	_acs_before=$(df $DF_OPT "$_acs_dir" 2>/dev/null | awk 'NR==2{print $4}')
	say "Мало места в $_acs_dir (свободно ${_acs_before:-?} КБ, нужно ${_acs_need} КБ) — запускаю автоматическую очистку…"

	# 1. Штатная уборка meridian-ctl (если установлена).
	for _acs_ctl in /opt/bin/meridian-ctl /usr/bin/meridian-ctl /opt/bin/qwdtt-ctl; do
		if [ -x "$_acs_ctl" ]; then
			"$_acs_ctl" cleanup >/dev/null 2>&1 || true
			break
		fi
	done

	_acs_now=$(df $DF_OPT "$_acs_dir" 2>/dev/null | awk 'NR==2{print $4}')
	if [ -n "$_acs_now" ] && [ "$_acs_now" -ge "$_acs_need" ] 2>/dev/null; then
		say "  очистка освободила $((_acs_now - ${_acs_before:-0})) КБ (свободно ${_acs_now} КБ) — продолжаю"
		return 0
	fi

	# 2. Встроенная безопасная зачистка (работает даже при старом/отсутствующем meridian-ctl).
	_acs_root=""
	case "$_acs_dir" in
		/opt/*|/opt) _acs_root="/opt" ;;
	esac
	if [ -n "$_acs_root" ]; then
		# 2a. Откатные копии и обрывки в backup и рядом с бинарями (не трогаем текущие живые бинари и TMPF).
		for _acs_bdir in "$_acs_root/var/backup/qwdtt" "$_acs_root/var/backup/meridian"; do
			[ -d "$_acs_bdir" ] || continue
			for _acs_f in "$_acs_bdir"/*; do
				[ -f "$_acs_f" ] || continue
				rm -f "$_acs_f" 2>/dev/null || true
			done
		done
		for _acs_c in qwdtt meridian qwdtt-web meridian-web meridian-dns meridian-antidpi meridian-route meridian-ctl qwdtt-ctl; do
			for _acs_f in "$_acs_dir/$_acs_c".bak "$_acs_dir/$_acs_c".bak.* "$_acs_dir/$_acs_c".prev.* \
			              "$_acs_dir/$_acs_c".prev-* "$_acs_dir/$_acs_c".pered-* "$_acs_dir/$_acs_c".prevprod \
			              "$_acs_dir/$_acs_c".old "$_acs_dir/$_acs_c".failed "$_acs_dir/$_acs_c".trim \
			              "$_acs_dir/$_acs_c".dl.*; do
				[ -e "$_acs_f" ] || [ -L "$_acs_f" ] || continue
				[ "$_acs_f" = "${TMPF:-}" ] && continue
				rm -f "$_acs_f" 2>/dev/null || true
			done
		done

		# 2b. Ротированные логи и обрезка раздувшихся логов > 64 КБ.
		for _acs_f in "$_acs_root"/var/log/qwdtt*.log.[0-9]* "$_acs_root"/var/log/meridian*.log.[0-9]* \
		              "$_acs_root"/var/log/qwdtt*.log.old "$_acs_root"/var/log/meridian*.log.old; do
			[ -f "$_acs_f" ] && rm -f "$_acs_f" 2>/dev/null || true
		done
		for _acs_f in "$_acs_root"/var/log/qwdtt.log "$_acs_root"/var/log/qwdtt-web.log \
		              "$_acs_root"/var/log/meridian.log "$_acs_root"/var/log/meridian-web.log \
		              "$_acs_root"/var/log/meridian-dns.log "$_acs_root"/var/log/meridian-antidpi.log; do
			[ -f "$_acs_f" ] || continue
			_acs_sz=$(wc -c < "$_acs_f" 2>/dev/null | tr -d ' ' || echo 0)
			if [ "${_acs_sz:-0}" -gt 65536 ] 2>/dev/null; then
				if tail -c 32768 "$_acs_f" > "$_acs_f.trim" 2>/dev/null && [ -s "$_acs_f.trim" ]; then
					mv -f "$_acs_f.trim" "$_acs_f" 2>/dev/null || rm -f "$_acs_f.trim" 2>/dev/null || true
				else
					: > "$_acs_f" 2>/dev/null || true
					rm -f "$_acs_f.trim" 2>/dev/null || true
				fi
			fi
		done

		# 2c. Старые снимки конфигов (живые конфиги не трогаем).
		for _acs_f in "$_acs_root"/etc/qwdtt/*.prev-* "$_acs_root"/etc/qwdtt/*.before-* \
		              "$_acs_root"/etc/qwdtt/*.pered-* "$_acs_root"/etc/qwdtt/*.bak-* \
		              "$_acs_root"/etc/meridian-antidpi/.init-shablon.sha256.prev-* \
		              "$_acs_root"/etc/meridian-antidpi/*.before-*; do
			[ -f "$_acs_f" ] && rm -f "$_acs_f" 2>/dev/null || true
		done

		# 2d. Кэш opkg (если есть).
		[ -d "$_acs_root/var/cache/opkg" ] && rm -f "$_acs_root/var/cache/opkg"/*.ipk 2>/dev/null || true

		# 2e. Схлопывание идентичных дублей бинарей (qwdtt/meridian, qwdtt-web/meridian-web) в симлинки.
		for _acs_pair in "qwdtt:meridian" "qwdtt-web:meridian-web"; do
			_acs_a="$_acs_dir/${_acs_pair%%:*}"; _acs_b="$_acs_dir/${_acs_pair##*:}"
			if [ -f "$_acs_a" ] && [ ! -L "$_acs_a" ] && [ -f "$_acs_b" ] && [ ! -L "$_acs_b" ]; then
				if cmp -s "$_acs_a" "$_acs_b" 2>/dev/null; then
					rm -f "$_acs_b" && ln -s "${_acs_pair%%:*}" "$_acs_b" 2>/dev/null || true
				fi
			fi
		done
	fi

	_acs_after=$(df $DF_OPT "$_acs_dir" 2>/dev/null | awk 'NR==2{print $4}')
	if [ -n "$_acs_after" ] && [ -n "$_acs_before" ] && [ "$_acs_after" -gt "$_acs_before" ] 2>/dev/null; then
		say "  очистка освободила $((_acs_after - _acs_before)) КБ (теперь свободно ${_acs_after} КБ)"
	fi
}

fetch_to_target() {
	SRCNAME="$1"; DEST="$2"; MINSIZE="$3"; KIND="${4:-elf}"
	_PANEL_STRICT="${5:-}"
	# FETCH_VERIFIED — БЫЛА ли сумма сверена с манифестом раздачи. Нужна тем, кто
	# после установки записывает эталон: эталон, записанный от файла, который
	# просто лёг, — это не эталон, а отпечаток, и сверка с ним не может покраснеть.
	FETCH_VERIFIED=0
	DDIR=$(dirname "$DEST")
	TMPF="$DDIR/.$(basename "$DEST").incoming"
	mkdir -p "$DDIR" 2>/dev/null || true
	if [ "$_PANEL_STRICT" = panel-manifest-required ] || [ "$_PANEL_STRICT" = client-pin-required ]; then
		# Do not remove an unknown incoming or associated diagnostic file.
		for _ps_file in "$TMPF" "$TMPF.err" "$TMPF.vstala" "$DDIR/.SHA256SUMS.$$" "$DDIR/.SHA256SUMS.$$.vstala"; do
			[ ! -e "$_ps_file" ] && [ ! -L "$_ps_file" ] || { say "Панель: временный файл уже существует"; return 1; }
		done
	fi
	rm -f "$TMPF" 2>/dev/null || true

	AVAILKB=$(df $DF_OPT "$DDIR" 2>/dev/null | awk 'NR==2{print $4}')
	# СКОЛЬКО НУЖНО — по НАСТОЯЩЕМУ размеру файла, а не по минимально допустимому.
	#
	# До 01.09.2026 здесь стояло MINSIZE — порог «меньше этого файл битый». Для
	# ядра это 1000000 байт при настоящих 3,9 МБ: проверка пропускала роутер с
	# двумя мегабайтами свободного, и он падал на середине записи. Порог годности
	# и требуемое место — разные величины, и подставлять одну вместо другой
	# значит иметь проверку, которая не может сработать там, где нужна.
	#
	# Настоящий размер спрашиваем у раздачи заголовком Content-Length. Не вышло
	# (сборка загрузчика без HEAD, источник не ответил) — откатываемся к MINSIZE и
	# ГОВОРИМ об этом: молча занизить требование хуже, чем занизить вслух.
	# Запас 1 МБ, не 512 КБ (правило владельца 25.09.2026, после аварии HERO).
	REMKB=$(remote_size_kb "$1")
	if [ -n "$REMKB" ] && [ "$REMKB" -gt 0 ] 2>/dev/null; then
		NEEDKB=$(( REMKB + 1024 ))
	else
		NEEDKB=$(( MINSIZE / 1024 + 1024 ))
		say "  размер $1 у раздачи не спросить — место проверяю по нижнему порогу ($NEEDKB КБ)"
	fi
	[ -n "$AVAILKB" ] || say "ВНИМАНИЕ: df на этом роутере не отвечает — свободное место НЕ проверено"
	if [ -n "$AVAILKB" ] && [ "$AVAILKB" -lt "$NEEDKB" ]; then
		auto_cleanup_for_space "$DDIR" "$NEEDKB"
		AVAILKB=$(df $DF_OPT "$DDIR" 2>/dev/null | awk 'NR==2{print $4}')
	fi
	_TMP_STAGE=0
	if [ -n "$AVAILKB" ] && [ "$AVAILKB" -lt "$NEEDKB" ]; then
		_ts_oldkb=0
		if [ "$KIND" = elf ] && [ -f "$DEST" ] && [ ! -L "$DEST" ]; then
			_ts_oldb=$( { wc -c < "$DEST"; } 2>/dev/null | tr -d ' ' )
			case "$_ts_oldb" in ''|*[!0-9]*) _ts_oldb=0 ;; esac
			_ts_oldkb=$(( (_ts_oldb + 1023) / 1024 ))
		fi
		_ts_tmpavail=$(df $DF_OPT /tmp 2>/dev/null | awk 'NR==2{print $4}')
		case "$_ts_tmpavail" in ''|*[!0-9]*) _ts_tmpavail=0 ;; esac
		if [ "$_ts_oldkb" -gt 0 ] && [ "$_ts_tmpavail" -ge 16384 ] && [ "$_ts_tmpavail" -gt "$NEEDKB" ] && \
		   [ $(( AVAILKB + _ts_oldkb )) -ge "$NEEDKB" ] && command -v sha256sum >/dev/null 2>&1; then
			_TMP_STAGE=1
			TMPF="/tmp/.$(basename "$DEST").incoming.$$"
			rm -f "$TMPF" 2>/dev/null || true
			say "  мало места в $DDIR (${AVAILKB} КБ из ${NEEDKB} КБ), но в /tmp свободно $((_ts_tmpavail / 1024)) МБ — включаю безопасную замену через /tmp (с проверкой SHA256 и ELF до удаления старого файла)"
		else
			say "Мало места в $DDIR: нужно ${NEEDKB} КБ, свободно ${AVAILKB} КБ — не хватает $((NEEDKB - AVAILKB)) КБ"
			say "Освободить: meridian-ctl cleanup"
			return 1
		fi
	fi
	_SUMS_DIR="$DDIR"
	[ "$_TMP_STAGE" = 1 ] && _SUMS_DIR="/tmp"

	GOT=0
	USEDBASE=""
	ERRF="$TMPF.err"
	# Строки хода (17.10.2026): крупные файлы (от 200 КБ или ELF) — «Подключаюсь к …», «Скачиваю …», раз в 10 с
	# «…скачано N из M», при отказе «источник не ответил — пробую следующий». Экран — fd 4 (открыт в MAIN);
	# нет его (функции подключены другим скриптом) — хода нет, всё прочее как было.
	_fh=0
	if [ "$KIND" = elf ] || { [ -n "$REMKB" ] && [ "$REMKB" -ge 200 ] 2>/dev/null; }; then
		{ true >&4; } 2>/dev/null && _fh=1
	fi
	_fh_imya=$(imya_fajla "$SRCNAME"); _fh_skazal=0; _fh_t0=0
	DL_HOD_VSEGO=0; [ -n "$REMKB" ] && DL_HOD_VSEGO=$(( REMKB * 1024 ))
	_fh_ost="$BASE_URLS"; DL_HOD=$_fh
	for base in $BASE_URLS; do
		_fh_ost=${_fh_ost#"$base"}; _fh_ost=${_fh_ost# }
		if [ "$_fh" = 1 ]; then
			etap "Подключаюсь к источнику: $(imya_istochnika "$base")…"
			if [ "$_fh_skazal" = 0 ]; then
				if [ "$DL_HOD_VSEGO" -gt 0 ]; then etap "Скачиваю $_fh_imya ($(razmer_chel "$DL_HOD_VSEGO"))…"; else etap "Скачиваю $_fh_imya…"; fi
				_fh_skazal=1
			fi
			_fh_t0=$(date +%s 2>/dev/null || echo 0)
		fi
		# stderr загрузчика НЕ выбрасываем: молчание при неудаче — это и есть то,
		# из-за чего 18.08.2026 полдня искали беду в сети и в раздаче, пока
		# падал сам wget. Причина печатается той же строкой, что и отказ.
		if dl "$TMPF" "$base/$SRCNAME" 2>"$ERRF"; then
			# Группировка: если файла нет, «can't open …» напечатала бы сама
			# оболочка, мимо 2>/dev/null (дефект апдейтера 18.08.2026).
			SZ=$( { wc -c < "$TMPF"; } 2>/dev/null | tr -d ' ')
			[ -n "$SZ" ] || SZ=0
			if [ "$SZ" -ge "$MINSIZE" ]; then
				if [ "$_PANEL_STRICT" = client-pin-required ]; then
					_client_want=$(meridian_client_pin "$SRCNAME") || return 1
					_client_sum=$(sha256sum "$TMPF" 2>/dev/null) || _client_sum=""
					if [ "${_client_sum%% *}" != "$_client_want" ] || [ -L "$TMPF" ] || [ ! -f "$TMPF" ]; then
						rm -f "$TMPF" 2>/dev/null || true
						say "Проверка клиента не прошла, пробую следующий источник"
						continue
					fi
					FETCH_VERIFIED=1
				elif [ "$_PANEL_STRICT" = panel-manifest-required ]; then
					# Bind this ELF to the manifest from THIS same source. If
					# absent or mismatched, discard it and try the next source.
					_ps_sums="$_SUMS_DIR/.SHA256SUMS.$$"; _ps_want=""; _ps_have=""
					if command -v sha256sum >/dev/null 2>&1 && dl "$_ps_sums" "$base/SHA256SUMS" 2>/dev/null; then
						_ps_want=$(awk -v target="$SRCNAME" '$2 == target {seen++; if (NF == 2) value=$1; else bad=1} END {if (seen == 1 && !bad) print value}' "$_ps_sums" 2>/dev/null)
						case "$_ps_want" in ''|*[!0-9a-f]*) _ps_want="";; esac
						[ "${#_ps_want}" -eq 64 ] || _ps_want=""
						if _ps_sha_line=$(sha256sum "$TMPF" 2>/dev/null); then
							_ps_have=$(printf '%s
' "$_ps_sha_line" | awk 'NR==1 {print $1}')
							case "$_ps_have" in ''|*[!0-9a-f]*) _ps_have="";; esac
							[ "${#_ps_have}" -eq 64 ] || _ps_have=""
						fi
					fi
					rm -f "$_ps_sums" 2>/dev/null || true
					if [ -z "$_ps_want" ] || [ "$_ps_want" != "$_ps_have" ]; then
						rm -f "$TMPF" 2>/dev/null || true
						say "Панель: сумма источника $base отсутствует или не совпадает — пробую следующий"
						continue
					fi
					FETCH_VERIFIED=1
				fi
				GOT=1; USEDBASE="$base"; break
			fi
			say "  с $base пришло $SZ Б (меньше $MINSIZE) — обрывок, беру следующий источник"
		else
			_rc=$?
			# Снятая по застою загрузка: первой строкой stderr оболочка пишет «Terminated», причина — строкой ниже.
			_why=$(sed -n '/загрузка встала/{p;q;}' "$ERRF" 2>/dev/null || true)
			[ -n "$_why" ] || _why=$(head -1 "$ERRF" 2>/dev/null)
			[ -n "$_why" ] || _why="код $_rc и ни слова в stderr (так выглядит падение по сигналу)"
			say "  с $base не вышло: $_why"
		fi
		if [ "$_fh" = 1 ]; then
			_fh_dt=$(( $(date +%s 2>/dev/null || echo 0) - _fh_t0 ))
			if [ -n "$_fh_ost" ]; then
				etap "  источник $(imya_istochnika "$base") не ответил за $_fh_dt с — пробую следующий: $(imya_istochnika "${_fh_ost%% *}")"
			else
				etap "  источник $(imya_istochnika "$base") не ответил за $_fh_dt с — других источников нет"
			fi
		fi
		rm -f "$TMPF" 2>/dev/null || true
	done
	DL_HOD=0
	rm -f "$ERRF" 2>/dev/null || true
	if [ "$GOT" != 1 ]; then
		rm -f "$TMPF" 2>/dev/null || true
		say "Не скачать $SRCNAME целиком ни с одного источника"
		return 1
	fi

	if [ "$KIND" = elf ]; then
		if ! head -c 4 "$TMPF" | grep -q "ELF"; then
			rm -f "$TMPF"
			say "$SRCNAME не ELF — источник отдал не то (страницу ошибки?)"
			return 1
		fi
	elif [ "$KIND" = yaml ]; then
		# ФАЙЛ ПОЛИТИКИ meridian-dns (meridian-dns-napryamuyu.yaml): начинается с
		# "version:", не ELF и не HTML-страница ошибки.
		if ! head -1 "$TMPF" | grep -q '^version:' || grep -qi '<html' "$TMPF"; then
			rm -f "$TMPF"
			say "$SRCNAME не похож на yaml-политику (нет заголовка version: или внутри разметка) — источник отдал не то"
			return 1
		fi
	elif [ "$KIND" = list ]; then
		# СПИСОК (снимки RU-адресов и доменов): первая строка — комментарий «# »,
		# разметки нет. Страница ошибки nginx начинается с «<html» и сюда не пройдёт.
		if ! head -1 "$TMPF" | grep -q '^# ' || grep -qi '<html' "$TMPF"; then
			rm -f "$TMPF"
			say "$SRCNAME не похож на список (нет заголовка «# » или внутри разметка) — источник отдал не то"
			return 1
		fi
	else
		if ! head -1 "$TMPF" | grep -q '^#!'; then
			rm -f "$TMPF"
			say "$SRCNAME не похож на скрипт (нет шебанга) — источник отдал не то"
			return 1
		fi
	fi

	# Сумма — если и опубликована, и есть чем считать. Не отказ при отсутствии
	# sha256sum на прошивке, но заметная строка.
	if [ "$FETCH_VERIFIED" != 1 ] && command -v sha256sum >/dev/null 2>&1; then
		SUMS="$_SUMS_DIR/.SHA256SUMS.$$"
		if dl "$SUMS" "$USEDBASE/SHA256SUMS" 2>/dev/null; then
			WANT=$(awk -v n="$SRCNAME" '$2 == n {print $1}' "$SUMS" 2>/dev/null | head -1)
			rm -f "$SUMS"
			if [ -n "$WANT" ]; then
				HAVE=$(sha256sum "$TMPF" | awk '{print $1}')
				if [ "$WANT" != "$HAVE" ]; then
					rm -f "$TMPF"
					say "Сумма $SRCNAME не совпала с опубликованной — файл не ставлю"
					return 1
				fi
				say "  сумма совпала ($(echo "$HAVE" | cut -c1-16))"
				FETCH_VERIFIED=1
			fi
		else
			rm -f "$SUMS" 2>/dev/null || true
		fi
	fi

	if [ "$_PANEL_STRICT" = client-pin-required ]; then
		if [ "$_TMP_STAGE" = 1 ]; then
			[ "$FETCH_VERIFIED" = 1 ] && chmod 755 "$TMPF" && \
				meridian_checked_version "$TMPF" && \
				meridian_standard_install_ok && _client_before=$(meridian_current_client) && \
				[ "$_client_before" = "$MERIDIAN_BEFORE_CLIENT" ] || {
					rm -f "$TMPF"; say "Клиент не запустился или файлы обновились параллельно. Замена отменена."; return 1;
				}
		else
			[ "$FETCH_VERIFIED" = 1 ] && chmod 755 "$TMPF" && \
				meridian_checked_version "$TMPF" && \
				meridian_standard_install_ok && _client_before=$(meridian_current_client) && \
				[ "$_client_before" = "$MERIDIAN_BEFORE_CLIENT" ] && \
				meridian_keep_previous && meridian_standard_install_ok && \
				[ "$(meridian_current_client)" = "$MERIDIAN_BEFORE_CLIENT" ] || {
					rm -f "$TMPF"; say "Клиент не запустился или файлы обновились параллельно. Замена отменена."; return 1;
				}
		fi
	fi
	if [ "$_TMP_STAGE" = 1 ]; then
		if [ "$FETCH_VERIFIED" != 1 ]; then
			rm -f "$TMPF"
			say "Отмена замены через /tmp: сумма $SRCNAME не подтверждена (старый $DEST не тронут)"
			return 1
		fi
		_ts_avail_now=$(df $DF_OPT "$DDIR" 2>/dev/null | awk 'NR==2{print $4}')
		_ts_newb=$( { wc -c < "$TMPF"; } 2>/dev/null | tr -d ' ' )
		case "$_ts_newb" in ''|*[!0-9]*) _ts_newb=0 ;; esac
		_ts_newkb=$(( (_ts_newb + 1023) / 1024 ))
		_ts_oldb=$( { wc -c < "$DEST"; } 2>/dev/null | tr -d ' ' )
		case "$_ts_oldb" in ''|*[!0-9]*) _ts_oldb=0 ;; esac
		_ts_oldkb=$(( (_ts_oldb + 1023) / 1024 ))
		if [ -n "$_ts_avail_now" ] && [ $(( _ts_avail_now + _ts_oldkb )) -lt $(( _ts_newkb + 256 )) ]; then
			rm -f "$TMPF"
			say "Отмена замены через /tmp: даже после удаления старого файла в $DDIR не хватит места"
			return 1
		fi
		case "$(basename "$DEST")" in
			qwdtt|meridian)
				for _ts_init in /opt/etc/init.d/S99qwdtt /opt/etc/init.d/S99meridian; do
					[ -x "$_ts_init" ] && "$_ts_init" stop >/dev/null 2>&1 || true
				done
				;;
			qwdtt-web|meridian-web)
				for _ts_init in /opt/etc/init.d/S98qwdtt-web /opt/etc/init.d/S98meridian-web; do
					[ -x "$_ts_init" ] && "$_ts_init" stop >/dev/null 2>&1 || true
				done
				;;
		esac
		say "  новый $SRCNAME проверен в /tmp — освобождаю место (удаляю старый $DEST) и записываю новый"
		rm -f "$DEST" || { rm -f "$TMPF"; say "Не удалось удалить старый $DEST"; return 1; }
		sync 2>/dev/null || true
		sleep 1
		if ! cp -f "$TMPF" "$DEST"; then
			say "ОШИБКА: не удалось записать $DEST (проверенный файл оставлен в $TMPF)"
			return 1
		fi
		chmod 755 "$DEST" 2>/dev/null || chmod +x "$DEST"
		sync 2>/dev/null || true
		rm -f "$TMPF"
		return 0
	fi
	mv -f "$TMPF" "$DEST" || { rm -f "$TMPF"; say "Не подменить $DEST"; return 1; }
	chmod +x "$DEST"
	return 0
}

# ---------- ЗАГРУЗЧИК: возможность ПРОВЕРЯЕТСЯ, а не предполагается ----------
#
# 18.08.2026 установка у нового клиента сорвалась дважды подряд, и оба раза из-за
# одной строки: DL="wget -q -T 5 -O". Ключ -T есть не во всякой сборке BusyBox
# (FEATURE_WGET_TIMEOUT), и там, где его нет, wget не ругается на незнакомый ключ,
# а ПАДАЕТ ПО СИГНАЛУ: «Segmentation fault», код 139. Воспроизведено на BusyBox
# 1.35: `wget -q -T 5 -O /dev/null <url>` — segfault, тот же вызов без -T работает.
# По логам nginx видно, что с того роутера в момент установки не пришло НИ ОДНОГО
# запроса, — то есть скачивание не начиналось вовсе, а человек читал «не скачать
# ни с одного источника» и искал беду в сети и в раздаче.
#
# Отсюда правило, которое здесь и исполняется: форма загрузчика не выбирается по
# вере, она ПРОБУЕТСЯ на маленьком файле, и в лог пишется, какая победила и чем
# не годились остальные. Молчаливого «не смог» больше нет.
DL=""
DL_ERR=""

# run_limited <секунд> <команда...> — ЖЁСТКИЙ предел по времени для загрузчика, у которого своего таймаута нет.
# 02.10.2026, живой случай у клиента (Keenetic arm64): «wget -T» падает, остаются формы без таймаута, и первый же
# источник, до которого клиент не достаёт (Париж), вешает BusyBox wget на минуты — и на пробе, и на каждом файле.
# Сторож проверяет раз в секунду и выходит сразу, как команда закончилась (долгих sleep-сирот не остаётся).
run_limited() {
	_rl_s="$1"; shift
	"$@" &
	_rl_p=$!
	(
		_rl_i=0
		while [ "$_rl_i" -lt "$_rl_s" ]; do
			sleep 1
			kill -0 "$_rl_p" 2>/dev/null || exit 0
			_rl_i=$((_rl_i + 1))
		done
		kill -TERM "$_rl_p" 2>/dev/null
		sleep 2
		kill -KILL "$_rl_p" 2>/dev/null
	) >/dev/null 2>&1 &
	_rl_w=$!
	_rl_r=0
	wait "$_rl_p" || _rl_r=$?
	kill "$_rl_w" 2>/dev/null || true
	wait "$_rl_w" 2>/dev/null || true
	return "$_rl_r"
}

# run_limited_file <секунд> <файл> <команда...> — run_limited плюс СТОРОЖ РОСТА (17.10.2026): если файл назначения
# DL_STALL секунд (30) не растёт, загрузка мёртвая — снимаем её сразу, не дожидаясь общего предела. Живой случай:
# 4G под белыми списками, соединение с Парижем замирает на середине клиента и висело бы до 600 с. Наблюдатель тот же
# один процесс, что у run_limited, и выходит, как только закончилась загрузка. Сняли по застою — в stderr строка
# с причиной (её печатает цикл источников), следующий источник качает файл заново, сумму сверяет SHA256SUMS.
run_limited_file() {
	_rf_s="$1"; _rf_f="$2"; shift 2
	rm -f "$_rf_f.vstala" 2>/dev/null || true
	"$@" &
	_rf_p=$!
	(
		_rf_i=0; _rf_last=-1; _rf_tiho=0
		while [ "$_rf_i" -lt "$_rf_s" ]; do
			sleep 1
			kill -0 "$_rf_p" 2>/dev/null || exit 0
			_rf_i=$((_rf_i + 1))
			_rf_sz=$( { wc -c < "$_rf_f"; } 2>/dev/null | tr -d ' ' ) || _rf_sz=0
			case "$_rf_sz" in ""|*[!0-9]*) _rf_sz=0 ;; esac
			if [ "$_rf_sz" -gt "$_rf_last" ]; then _rf_last=$_rf_sz; _rf_tiho=0; else _rf_tiho=$((_rf_tiho + 1)); fi
			# Ход загрузки (17.10.2026, владелец: «чтобы не казалось, что завис»): раз в 10 с, только если включён.
			if [ "${DL_HOD:-0}" = 1 ] && [ $((_rf_i % ${DL_HOD_SHAG:-10})) = 0 ]; then
				if [ "${DL_HOD_VSEGO:-0}" -gt 0 ] 2>/dev/null; then
					_rf_t="  …скачано $(razmer_chel "$_rf_sz") из $(razmer_chel "$DL_HOD_VSEGO")"
				else
					_rf_t="  …ещё качаю ($(razmer_chel "$_rf_sz"))"
				fi
				echo "[meridian] $_rf_t" >&4 2>/dev/null || true
				echo "[meridian] $_rf_t" >> "$QWDTT_INSTALL_LOG" 2>/dev/null || true
			fi
			if [ "$_rf_tiho" -ge "${DL_STALL:-30}" ]; then
				echo "$_rf_sz" > "$_rf_f.vstala" 2>/dev/null || true
				break
			fi
		done
		kill -TERM "$_rf_p" 2>/dev/null
		sleep 2
		kill -KILL "$_rf_p" 2>/dev/null
	) >/dev/null 2>&1 &
	_rf_w=$!
	_rf_r=0
	wait "$_rf_p" || _rf_r=$?
	kill "$_rf_w" 2>/dev/null || true
	wait "$_rf_w" 2>/dev/null || true
	if [ -f "$_rf_f.vstala" ]; then
		echo "загрузка встала: ${DL_STALL:-30} с без новых данных (успело прийти $(cat "$_rf_f.vstala" 2>/dev/null) Б) — снял её" >&2
		rm -f "$_rf_f.vstala" 2>/dev/null || true
		[ "$_rf_r" != 0 ] || _rf_r=1
	fi
	return "$_rf_r"
}

# razmer_chel <байт> — «4,2 МБ» / «730 КБ» (запятая, как пишут люди).
razmer_chel() {
	awk -v b="${1:-0}" 'BEGIN { if (b >= 1048576) { s = sprintf("%.1f МБ", b / 1048576); sub(/\./, ",", s); print s }
		else if (b >= 1024) printf "%d КБ\n", int(b / 1024 + 0.5); else printf "%d Б\n", b }'
}
# imya_fajla <имя в раздаче> — что качаем, словами (в тексте для людей внутренних имён нет).
imya_fajla() {
	case "$1" in
		qwdtt-web*) echo "панель" ;;
		qwdtt-init*) echo "автозапуск клиента" ;;
		qwdtt-ctl|meridian-ctl) echo "meridian-ctl" ;;
		qwdtt-probe*) echo "пробник" ;;
		qwdtt-*|meridian-4.3.29.3-*) echo "клиент" ;;
		meridian-route*) echo "движок маршрутов" ;;
		meridian-dns*|ustanovka-dns*) echo "сервер DNS" ;;
		ustanovka-antidpi*|*antidpi*) echo "anti-DPI" ;;
		ustanovka-napryamuyu*) echo "список «напрямую»" ;;
		ru-*) echo "список адресов РФ" ;;
		*) echo "файл $1" ;;
	esac
}
# imya_istochnika <база> — откуда качаем, словами.
imya_istochnika() {
	case "$1" in
		*45.10.247.23*) echo "зеркало RU" ;;
		*githubusercontent*|*github.com*) echo "GitHub" ;;
		*138.124.78.252*) echo "сервер" ;;
		http://10.77.77.1:*|http://10.78.77.1:*) echo "шлюз внутри туннеля" ;;
		local://*) echo "офлайн-комплект" ;;
		*) _ii=${1#*://}; echo "${_ii%%/*}" ;;
	esac
}

# dl — загрузка выбранной формой. В файл — всегда со сторожем роста (run_limited_file, общий предел 600 с, DL_LIMIT):
# свой таймаут curl/wget ловит мёртвое соединение, но не всякое «замершее на середине». В поток (dl - …) — как было:
# формы с собственным таймаутом идут как есть, формы без него получают предел 600 с.
dl() {
	case "${2:-}" in
		local://*)
			_dl_src="${2#local://}"
			[ -f "$_dl_src" ] || return 1
			if [ "$1" = "-" ]; then cat "$_dl_src"; else cp "$_dl_src" "$1"; fi
			return $? ;;
	esac
	case "$1" in
		-)
			case "$DL" in
				"wget -q -O"|"timeout 600 wget -q -O") run_limited "${DL_LIMIT:-600}" $DL "$@" ;;
				*) $DL "$@" ;;
			esac ;;
		*) run_limited_file "${DL_LIMIT:-600}" "$1" $DL "$@" ;;
	esac
}

probe_form() { # probe_form "форма" "база" — скачать пробный файл
	_out="$RUN_DIR/.dlprobe.$$"
	rm -f "$_out" "$_out.err" 2>/dev/null || true
	# Проба — короткая (15 с), а не как сама загрузка: недоступный источник отсеивается за секунды.
	_pform="$1"
	case "$1" in
		"wget -q -O") : ;;
		"timeout 600 wget -q -O") _pform="wget -q -O" ;;
	esac
	if run_limited 15 $_pform "$_out" "$2/VERSION_CLIENT" >/dev/null 2>"$_out.err"; then
		if [ -s "$_out" ]; then
			rm -f "$_out" "$_out.err" 2>/dev/null || true
			return 0
		fi
		DL_ERR="ответ пустой"
	else
		_rc=$?
		DL_ERR=$(head -1 "$_out.err" 2>/dev/null)
		# Пустой stderr при ненулевом коде — это и есть падение по сигналу:
		# оболочка печатает «Segmentation fault» от своего имени, а сама
		# программа не успевает сказать ничего. 124/137/143 — снят сторожем за таймаут.
		case "$_rc" in
			124|137|143) [ -n "$DL_ERR" ] || DL_ERR="источник не ответил за 15 с" ;;
		esac
		[ -n "$DL_ERR" ] || DL_ERR="код $_rc и ни слова в stderr (так выглядит падение по сигналу)"
	fi
	rm -f "$_out" "$_out.err" 2>/dev/null || true
	return 1
}

try_form() { # try_form "форма" — годится ли она хоть с одним источником
	# Проверяются ВСЕ источники, а не до первого живого: недоступные (у клиента из РФ это обычно Париж) отсеиваются
	# здесь один раз, и дальше установщик ходит только к живым — иначе каждый файл заново ждал бы мёртвый адрес.
	_tf_good=""; _tf_first=""; _tf_mertv=""
	for _b in $BASE_URLS; do
		etap "Проверяю источник: $(imya_istochnika "$_b") (около 15 секунд)"
		if probe_form "$1" "$_b"; then
			_tf_good="${_tf_good:+$_tf_good }$_b"
			[ -n "$_tf_first" ] || _tf_first="$_b"
		else
			_tf_mertv="${_tf_mertv:+$_tf_mertv
}  источник $_b не отвечает ($DL_ERR) — дальше его не использую"
			_tf_err="$DL_ERR"
		fi
	done
	if [ -n "$_tf_good" ]; then
		DL="$1"
		BASE_URLS="$_tf_good"
		# Про недоступные источники говорим, только когда форма сама рабочая: иначе (форма падает) это не про источники.
		[ -z "$_tf_mertv" ] || say "$_tf_mertv"
		say "Загрузчик: $1 (проверен на $_tf_first)"
		return 0
	fi
	DL_ERR="${_tf_err:-$DL_ERR}"
	say "  форма «$1» не годится: $DL_ERR"
	return 1
}

# remote_size_kb — сколько весит файл в раздаче, в КБ. Пусто, если не узнать.
#
# Спрашиваем ЗАГОЛОВКОМ, не скачивая: смысл в том, чтобы отказать ДО записи на
# флеш, а не после. Ходим по тем же источникам и в том же порядке, что и сама
# загрузка, — первый ответивший и отвечает.
remote_size_kb() {
	_rname="$1"
	for _b in $BASE_URLS; do
		case "$_b" in
			local://*)
				_lf="${_b#local://}/$_rname"
				if [ -f "$_lf" ]; then
					_len=$(wc -c < "$_lf" 2>/dev/null | tr -d ' \r\n')
					case "$_len" in ""|*[!0-9]*) ;; *) echo $(( (_len + 1023) / 1024 )); return 0 ;; esac
				fi
				continue ;;
		esac
		_len=""
		if command -v curl >/dev/null 2>&1; then
			_len=$(curl -fsSI --connect-timeout 5 --max-time 20 "$_b/$_rname" 2>/dev/null |
				awk 'tolower($1) == "content-length:" { print $2 }' | tr -d '\r' | tail -1)
		fi
		if [ -z "$_len" ] && command -v wget >/dev/null 2>&1; then
			# У BusyBox wget нет --spider с заголовками в каждой сборке, поэтому
			# берём -S и читаем заголовки из stderr, ничего не сохраняя.
			# 17.10.2026: под ПРЕДЕЛОМ. Без него замершее на середине соединение вешало установку здесь навсегда
			# (стенд 24.2: BusyBox wget качает файл целиком в /dev/null, и на 4G под белыми списками это и есть
			# «Ставлю клиент» без движения). Заголовки приходят первыми, их хватает и после снятия по пределу.
			_len=$(run_limited 15 wget -S -O /dev/null "$_b/$_rname" 2>&1 |
				awk 'tolower($1) == "content-length:" { print $2 }' | tr -d '\r' | tail -1)
		fi
		case "$_len" in
			""|*[!0-9]*) continue ;;
		esac
		echo $(( (_len + 1023) / 1024 ))
		return 0
	done
	return 1
}

pick_downloader() {
	mkdir -p "$RUN_DIR" 2>/dev/null || true
	case "${BASE_URLS:-}" in
		local://*)
			_ldir="${BASE_URLS#local://}"
			if [ -f "$_ldir/SHA256SUMS" ]; then
				DL="local"
				say "Источник: локальный офлайн-комплект ($_ldir)"
				return 0
			fi
			die "Офлайн-комплект не найден или неполный: $_ldir" ;;
	esac
	if command -v curl >/dev/null 2>&1; then
		try_form "curl -fsSL --connect-timeout 5 --max-time 600 -o" && return 0
	fi
	if command -v wget >/dev/null 2>&1; then
		# Не пробуем -T на BusyBox wget: на части сборок он вызывает SIGSEGV.
		# -T разрешаем только если это точно GNU Wget; иначе ограничиваем внешним timeout.
		if wget --version 2>&1 | grep -qi 'GNU Wget'; then
			try_form "wget -q -T 15 -O" && return 0  # bb-ok: проверено GNU Wget
		fi
		if command -v timeout >/dev/null 2>&1; then
			try_form "timeout 600 wget -q -O" && return 0
		fi
		try_form "wget -q -O" && return 0
	fi
	# САМОЛЕЧЕНИЕ ЧЕРЕЗ opkg — 15.09.2026, живой случай: у клиента на Entware
	# оказался ГОЛЫЙ BusyBox wget (из самой прошивки, без SSL) — тот же класс
	# отказа, что и здесь («ни одна форма не сработала»), только раньше:
	# BusyBox wget не умеет схему https вовсе и отвечает «not an http or ftp
	# url», приняв её за незнакомый протокол, а не за проблему сети.
	#
	# Пробуем ОДИН раз, только если opkg есть (то есть Entware уже стоит) —
	# на OpenWrt (apk/opkg с полноценными пакетами) до этой ветки в принципе
	# не должны были дойти: uclient-fetch там c TLS уже штатно.
	#
	# ОБА ПАКЕТА СРАЗУ, ОДНОЙ КОМАНДОЙ — wget-ssl И ca-certificates. Живой
	# случай 15.09.2026, ВТОРАЯ дверь того же класса дефекта (правило 51):
	# после установки одного wget-ssl проба честно провалилась заново, но уже
	# по ДРУГОЙ причине — «cannot verify dl.meridianvpn.org's certificate...
	# Unable to locally verify the issuer's authority» (на Entware без пакета
	# ca-certificates у wget-ssl попросту нет корневых сертификатов, которым
	# можно доверять). Ставить оба пакета вместе безопасно и тогда, когда один
	# из них уже стоит — opkg install на уже установленном пакете не ломает
	# ничего, просто не делает ничего лишнего.
	if command -v opkg >/dev/null 2>&1; then
		say "Загрузчик без HTTPS (или без доверенных сертификатов) — пробую поставить wget-ssl и ca-certificates через opkg (одна попытка)…"
		if opkg update >/dev/null 2>&1 && opkg install wget-ssl ca-certificates >/dev/null 2>&1; then
			DL=""; DL_ERR=""
			if command -v curl >/dev/null 2>&1; then
				try_form "curl -fsSL --connect-timeout 5 --max-time 600 -o" && { say "Починилось: wget-ssl/ca-certificates поставлены через opkg."; return 0; }
			fi
			if wget --version 2>&1 | grep -qi 'GNU Wget'; then
				try_form "wget -q -T 15 -O" && { say "Починилось: wget-ssl/ca-certificates поставлены через opkg."; return 0; }  # bb-ok: проверено GNU Wget
			fi
			if command -v timeout >/dev/null 2>&1; then
				try_form "timeout 600 wget -q -O" && { say "Починилось: wget-ssl/ca-certificates поставлены через opkg."; return 0; }
			fi
			try_form "wget -q -O" && { say "Починилось: wget-ssl/ca-certificates поставлены через opkg."; return 0; }
		fi
		say "  opkg install wget-ssl ca-certificates не помог (или сети для него самого не было)"
	fi
	say "Ни одна форма загрузчика не сработала ни с одним источником."
	say "Проверь руками с этого же роутера:"
	for _hb in ${BASE_URLS_VSE:-$BASE_URLS}; do say "  wget -q -O /tmp/пробa $_hb/VERSION_CLIENT; echo код=\$?"; done
	die "Скачивать нечем: ни curl, ни wget здесь не работают (последняя причина: $DL_ERR). Если это Entware — поставьте вручную: opkg update && opkg install wget-ssl ca-certificates"
}

# owrt_tun_obespechit — /dev/net/tun к моменту старта клиента. Без него клиент
# выбирает путь, авторизуется и затем по кругу падает на CreateTUN — трафика нет,
# а снаружи «служба работает» (живой случай 11.10.2026). Порядок: модуль tun уже
# есть, но не загружен → modprobe/insmod; модуля нет → kmod-tun и снова загрузка;
# модуль (или tun в ядре) есть, а узла нет → mknod. Код 1 — не вышло ничем.
owrt_tun_zagruzhen() { grep -q '^tun ' /proc/modules 2>/dev/null || [ -e /sys/class/misc/tun ]; }
owrt_tun_obespechit() {
	[ -c /dev/net/tun ] && return 0
	owrt_tun_zagruzhen || modprobe tun 2>/dev/null || insmod tun 2>/dev/null || true
	if [ ! -c /dev/net/tun ] && ! owrt_tun_zagruzhen; then
		say "нет /dev/net/tun — ставлю kmod-tun"
		install_pkg_openwrt kmod-tun || true
		modprobe tun 2>/dev/null || insmod tun 2>/dev/null || true
	fi
	if [ ! -c /dev/net/tun ] && owrt_tun_zagruzhen; then
		mkdir -p /dev/net 2>/dev/null && mknod /dev/net/tun c 10 200 2>/dev/null || true
	fi
	[ -c /dev/net/tun ] || return 1
	# Автозагрузка после перезагрузки: kmod-tun обычно кладёт /etc/modules.d/30-tun сам.
	if grep -q '^tun ' /proc/modules 2>/dev/null && ! grep -qsw tun /etc/modules.d/* 2>/dev/null; then
		note_created /etc/modules.d/30-tun
		mkdir -p /etc/modules.d 2>/dev/null && echo tun > /etc/modules.d/30-tun 2>/dev/null || true
	fi
	return 0
}
owrt_tun_otkaz() {
	_otr_rel=$(sed -n "s/^DISTRIB_RELEASE='\\(.*\\)'/\\1/p; s/^DISTRIB_TARGET='\\(.*\\)'/\\1/p" /etc/openwrt_release 2>/dev/null | tr '\n' ' ') || true
	die "Нет /dev/net/tun — без него туннель не создаётся, поэтому установку останавливаю до запуска службы. Модуль tun не загрузился, пакет kmod-tun не поставился. Ядро: $(uname -r 2>/dev/null), прошивка: ${_otr_rel:-не прочитать}. Обычно это значит, что для этой сборки прошивки в репозитории нет подходящего kmod-tun (самосборная или устаревшая прошивка). Поставьте вручную: opkg update && opkg install kmod-tun (на OpenWrt 25 — apk add kmod-tun), затем запустите установку снова."
}

# install_pkg_openwrt <имя> — поставить системный пакет через то, что есть:
# apk (OpenWrt 25+) или opkg (24.10 и старше). Тот же порядок менеджеров, что
# в detect_arch, не завязан на его переменные — вызывается независимо и может
# понадобиться раньше architecture-детекции.
install_pkg_openwrt() {
	# ТРИ ПОПЫТКИ С ПАУЗОЙ (авария 30.09.2026, Xiaomi AX3000T): на чистом роутере
	# списка пакетов нет, а загрузка с downloads.openwrt.org рвалась (wget код 4) —
	# единственная попытка оставляла роутер без kmod-tun, и клиент не стартовал.
	_ipo_pkg="$1"; _ipo_i=0
	while [ "$_ipo_i" -lt 3 ]; do
		_ipo_i=$((_ipo_i + 1))
		if command -v apk >/dev/null 2>&1; then
			apk add "$_ipo_pkg" >/dev/null 2>&1 && return 0
			apk update >/dev/null 2>&1 || true
		elif command -v opkg >/dev/null 2>&1; then
			opkg install "$_ipo_pkg" >/dev/null 2>&1 && return 0
			opkg update >/dev/null 2>&1 || true
		else
			return 1
		fi
		[ "$_ipo_i" -lt 3 ] && sleep 5
	done
	# последняя попытка — после последнего update
	if command -v apk >/dev/null 2>&1; then apk add "$_ipo_pkg" >/dev/null 2>&1 && return 0; fi
	if command -v opkg >/dev/null 2>&1; then opkg install "$_ipo_pkg" >/dev/null 2>&1 && return 0; fi
	return 1
}

# setup_openwrt_firewall — зона meridian + переход lan→meridian в fw4.
#
# 15.09.2026, отмашка владельца: «kmod-tun, ip-full и правка фаервола — это
# всё должен делать установщик на автомате». Разбор КОТА 1: интерфейс
# meridian (TUN, клиент создаёт его напрямую, не через UCI network) не входит
# ни в одну зону fw4, а forward там DROP по умолчанию — транзит в туннель
# отбрасывался ДАЖЕ когда DNS, набор, метка и таблица маршрутизации работали
# верно. Без этой правки сайты отвечают ERR_CONNECTION_REFUSED независимо от
# всего остального. Конфигурация проверена им живьём на роутере владельца
# (счётчик accept_to_meridian растёт).
#
# ИДЕМПОТЕНТНО. install.sh зовётся и повторно — на уже настроенном роутере.
# Проверка ПЕРЕД записью, а не после: чужую правку зоны meridian (если
# человек сам подправил что-то внутри) переписывать нельзя, поэтому при уже
# существующей секции — молчим и выходим, как и у dnsmasq confdir.
setup_openwrt_firewall() {
	# ПРОВЕРКА UCI НУЖНА РАДИ ТОЧНОЙ ПРИЧИНЫ, А НЕ РАДИ ЗАЩИТЫ ОТ ПАДЕНИЯ —
	# и это стоит сказать честно, иначе следующий читатель решит, что тут два
	# предохранителя от одного и того же (правило 36).
	#
	# От падения защищает цепочка `&&` ниже: под `set -e` безусловный
	# `uci set` на прошивке без uci падал бы с кодом 127 и ронял ВЕСЬ
	# установщик посреди работы (поймано прогоном 15.09.2026 — 17 красных в
	# разделе полной установки OpenWrt при эталоне без них; проверено
	# мутацией: со снятой этой проверкой, но с цепочкой, установка
	# продолжается). Разница только в словах для человека: здесь он слышит
	# «нет uci», а не общее «не удалось записать», и сразу знает, что чинить.
	if ! command -v uci >/dev/null 2>&1; then
		say "ВНИМАНИЕ: нет uci — зону межсетевого экрана не настроить. Без неё транзит в туннель будет отброшен (forward у fw4 по умолчанию DROP)."
		return 0
	fi
	if uci -q get firewall.meridian >/dev/null 2>&1; then
		say "межсетевой экран: зона meridian уже настроена — не трогаю"
		return 0
	fi
	# ЦЕПОЧКА ЧЕРЕЗ &&, А НЕ СТРОКИ ПОДРЯД, И ТОЖЕ ИЗ-ЗА set -e: одиночный
	# `uci set`, упавший на середине (конфиг только для чтения, битая секция),
	# оборвал бы установку вместо того, чтобы сказать человеку. В цепочке
	# первая же неудача останавливает остальные и уходит в внятный отказ, а
	# сама установка продолжается — без зоны обход не заработает, но
	# половинной установки не останется.
	if uci set firewall.meridian=zone \
		&& uci set firewall.meridian.name='meridian' \
		&& uci set firewall.meridian.input='REJECT' \
		&& uci set firewall.meridian.output='ACCEPT' \
		&& uci set firewall.meridian.forward='REJECT' \
		&& uci set firewall.meridian.masq='1' \
		&& uci set firewall.meridian.mtu_fix='1' \
		&& uci add_list firewall.meridian.device='meridian' \
		&& uci set firewall.meridian_fwd=forwarding \
		&& uci set firewall.meridian_fwd.src='lan' \
		&& uci set firewall.meridian_fwd.dest='meridian' \
		&& uci commit firewall
	then
		# Перезапуск экрана — отдельно от записи настройки: он может не
		# сработать (служба не поднята в этот момент), и это НЕ повод считать
		# настройку неудавшейся — она уже в конфиге и применится при
		# следующем старте firewall.
		/etc/init.d/firewall restart >/dev/null 2>&1 || \
			say "настройка записана, но перезапуск экрана не прошёл — применится при следующем старте firewall"
		say "межсетевой экран настроен: зона meridian + переход lan→meridian"
	else
		say "ВНИМАНИЕ: не удалось записать зону meridian в настройку экрана — транзит в туннель будет отброшен (forward у fw4 по умолчанию DROP). Проверьте: uci show firewall"
	fi
}

check_env() {
	# ПЛАТФОРМА ОБЯЗАНА БЫТЬ ОПОЗНАНА. Пустая означает «ни Entware, ни procd» —
	# раскладывать файлы наугад здесь нельзя, и отказ до первой записи дешевле
	# половинной установки, которую потом никто не найдёт.
	# ЗНАЧЕНИЙ РОВНО ДВА, И ПРОВЕРЯЕМ ИМЕННО ИХ, а не «непустоту».
	#
	# Стенд поймал это сразу: QWDTT_PLATFORM=" " (пробел) — непустая строка, и
	# проверка `-z` её пропускала. Дальше установщик шёл с платформой-пробелом,
	# все ветки `= "openwrt"` давали ложь, и он молча ставил как на Entware —
	# то есть раскладывал файлы в /opt на прошивке, где /opt не бывает.
	# Словарь из двух литералов вместо признака «что-то задано» (тот же приём,
	# которым кот 1 закрыл rezhim в своём статусе).
	case "${PLATFORM:-}" in
		entware|openwrt) : ;;
		*) die "Не опознать систему: нет ни Entware (/opt/etc/init.d), ни procd (/etc/init.d + /etc/rc.common). Если это OpenWrt — поставьте пакет procd; если Keenetic — сначала Entware." ;;
	esac
	say "Система: $PLATFORM (файлы в $INSTALL_DIR, настройки в $CONF_DIR)"
	if [ "$PLATFORM" = "openwrt" ]; then
		# nft — не «желательно», а условие работы: экран и наборы здесь только
		# на нём. Без него установка дойдёт до конца и не заработает вовсе.
		command -v nft >/dev/null 2>&1 || die "Нет nft — на этой прошивке наборы и пометку ставить нечем. Поставьте: opkg update ; opkg install nftables (или apk add nftables)"
		# dnsmasq держит :53 и получает от нас строки nftset=. Без него обход по
		# доменам не заработает, и это надо сказать ДО установки, а не после.
		command -v dnsmasq >/dev/null 2>&1 || say "ВНИМАНИЕ: dnsmasq не найден — обход по доменам работать не будет, пока его нет."

		# ТРИ НЕЗАВИСИМЫЕ ПРИЧИНЫ ОДНОГО СИМПТОМА «ОБХОД НЕ РАБОТАЕТ» —
		# 15.09.2026, отмашка владельца после разбора КОТА 1: «kmod-tun,
		# ip-full и правка фаервола — это всё должен делать установщик на
		# автомате». Без любой из трёх остальные две ничего не решают.
		if [ ! -c /dev/net/tun ]; then
			if owrt_tun_obespechit; then
				say "/dev/net/tun есть (модуль tun загружен)"
			else
				owrt_tun_otkaz
			fi
		fi
		# ip-full — БЕЗ него /sbin/ip это BusyBox-апплет без `ip rule add
		# fwmark`. meridian-route-hold это обнаруживает сам и держит nft-пол
		# (безопасно, но молча — видно только в logread, не в панели). Ставим
		# заранее, чтобы до этой заглушки дело не доходило вовсе. `apk add
		# ip-full` сам прописывает alternative /sbin/ip -> /usr/libexec/ip-full,
		# meridian-route-hold подхватывает это при следующем старте без
		# переустановки.
		install_pkg_openwrt ip-full || say "ВНИМАНИЕ: ip-full не поставился — meridian-route-hold сам обнаружит нехватку правил по метке и переключится на безопасный nft-пол, но лучше поставить: apk add ip-full (или opkg install ip-full)"

		# ПРАВКА FIREWALL — САМАЯ ВАЖНАЯ ИЗ ТРЁХ. Интерфейс meridian не входит
		# ни в одну зону fw4, а forward там DROP по умолчанию: транзит в туннель
		# отбрасывался ДАЖЕ когда DNS, набор, метка и таблица маршрутизации —
		# всё работало верно (ERR_CONNECTION_REFUSED при полностью исправном
		# остальном). Разбор и рабочая конфигурация — КОТ 1, проверено им живьём.
		setup_openwrt_firewall
		owrt_zona_raw_imena
	fi
	[ -c /dev/net/tun ] || say "ВНИМАНИЕ: нет /dev/net/tun. OpenWRT: opkg install kmod-tun; Keenetic: включи компонент VPN."
	# Каталоги по карте размещения (см. РАЗМЕЩЕНИЕ-НА-РОУТЕРЕ.md): у каждого
	# назначения ровно одно место, чтобы уборка была одной командой, а не поиском
	# по памяти.
	# /opt/var/run — парковое место для маркеров клиента. На OpenWrt его нет и
	# создавать не надо: там рабочий каталог задаётся qwdtt-run (QWDTT_RUN=/var/run),
	# а лишний /opt на чистой прошивке — это мусор, который потом ищут глазами.
	if [ "$PLATFORM" = "openwrt" ]; then
		mkdir -p "$INSTALL_DIR" "$CONF_DIR" "$BACKUP_DIR" "$RUN_DIR" 2>/dev/null || true
	else
		mkdir -p "$INSTALL_DIR" "$CONF_DIR" "$(dirname "$LOG_FILE")" \
		         "$BACKUP_DIR" /opt/var/run "$RUN_DIR" 2>/dev/null || true
	fi
	say "Источники обновлений: $BASE_URLS"
	if ! _bad=$(base_urls_sane); then
		die "Список источников негоден: $_bad"
	fi
	pick_downloader
	# ПОСЛЕ pick_downloader, НЕ РАНЬШЕ: фиду нужен $DL (форма загрузчика), а
	# она становится известна только здесь.
	#
	# `true` ПОСЛЕДНЕЙ СТРОКОЙ ОБЯЗАТЕЛЕН — и это снова про set -e (третий раз
	# за 15.09.2026, см. соседние уроки про say_panel_started и
	# setup_openwrt_firewall). Эта строка была ПОСЛЕДНЕЙ в check_env: на
	# Entware условие ложно, весь оператор `[ ... ] && ...` возвращает 1 БЕЗ
	# вызова функции — а это и есть код возврата check_env как последней
	# выполненной команды, и под set -e установщик падал сразу после
	# check_env НА ЛЮБОЙ ПЛАТФОРМЕ, кроме OpenWrt. Поймано прогоном: 38
	# красных из 130 вместо эталонных 2 из 137, причём ломались сценарии, не
	# имеющие отношения к apk (Entware-установка, повторный запуск, qwdtt-ctl
	# repair) — именно потому, что падало ДО них, в самом конце check_env.
	[ "$PLATFORM" = "openwrt" ] && setup_openwrt_apk_feed
	[ "$PLATFORM" = "openwrt" ] && setup_openwrt_opkg_feed
	true
}

# setup_openwrt_apk_feed -- добавить свой фид apk (feed.meridianvpn.org), чтобы
# meridian-web (и что появится следом) можно было ставить/обновлять штатной
# командой apk, а не только через install.sh заново.
#
# 15.09.2026, владелец: "можно ли запушить наш установщик или отдельные модули
# в стандартные репозитории openwrt" -- свой фид вместо официального дерева
# (там чужой ревью и чужой buildroot, а по содержанию клиента для обхода
# блокировок могут завернуть ещё на этапе рассмотрения).
#
# ТОЛЬКО ДЛЯ apk. Пакеты собраны в формате apk-tools v3 (бинарный индекс adb) --
# то, чем сама OpenWrt 24.10+ пользуется. Под opkg (ipk, старый текстовый
# Packages) фида пока нет -- отдельная задача, не молчаливое расширение этой.
# APK_ETC -- ПЕРЕОПРЕДЕЛЯЕМЫЙ ПУТЬ, тем же приёмом, что INSTALL_DIR/CONF_DIR
# выше (QWDTT_*_DIR). Без этого проверка на своей машине писала бы прямо в
# РЕАЛЬНЫЙ /etc/apk хоста, на котором гоняется прогон, а не в песочницу теста
# (найдено 15.09.2026: ручная проверка проводки оставила /etc/apk/keys и
# /etc/apk/repositories.d на сервере сборки -- убраны, но урок в том, что
# именно ЭТОТ путь во всей функции был жёстко зашит, пока остальной install.sh
# уже давно так не делает нигде).
APK_ETC="${QWDTT_APK_ETC:-/etc/apk}"

setup_openwrt_apk_feed() {
	command -v apk >/dev/null 2>&1 || return 0
	[ -n "$ARCH" ] || return 0
	FEED_URL="https://feed.meridianvpn.org/$ARCH/packages.adb"
	mkdir -p "$APK_ETC/keys" "$APK_ETC/repositories.d"
	if [ "$(cat "$APK_ETC/repositories.d/meridian.list" 2>/dev/null)" != "$FEED_URL" ]; then
		echo "$FEED_URL" > "$APK_ETC/repositories.d/meridian.list"
	fi
	# КЛЮЧ -- ПОЛНОСТЬЮ НАШ ФАЙЛ, ПЕРЕЗАПИСЫВАЕМ БЕЗ ПРОВЕРКИ СУЩЕСТВОВАНИЯ.
	# В отличие от firewall.meridian (там мог быть чужой ручной довесок), этот
	# файл никто, кроме нас, не пишет -- идемпотентность здесь не "не трогать
	# чужое", а "привести к текущему верному значению".
	if dl "$APK_ETC/keys/meridian-apk.pub.new" "https://feed.meridianvpn.org/keys/meridian-apk.pub" \
		&& [ -s "$APK_ETC/keys/meridian-apk.pub.new" ]; then
		mv -f "$APK_ETC/keys/meridian-apk.pub.new" "$APK_ETC/keys/meridian-apk.pub"
		say "фид «Меридиан» добавлен: apk update && apk add meridian-web"
		install_openwrt_luci_app
	else
		rm -f "$APK_ETC/keys/meridian-apk.pub.new"
		say "ВНИМАНИЕ: не удалось скачать ключ доверия фида -- apk update будет отказывать на непроверенной подписи, пока файл $APK_ETC/keys/meridian-apk.pub не появится"
	fi
}

# install_openwrt_luci_app -- пункт меню «Меридиан» в самой LuCI (Службы ->
# Меридиан, рамка с панелью внутри), пакет luci-app-meridian из нашего же
# фида. Владелец 15.09.2026: "мне нужна в панели openwrt чтобы было видно
# Меридиан" -- сделано и обкатано живьём на его роутере, здесь то же самое
# автоматом при установке, без ручного apk add.
#
# ТОЛЬКО ЕСЛИ LUCI УЖЕ СТОИТ. Пакет тянет luci-base как зависимость -- apk
# поставил бы её и на headless-роутере без веб-морды вовсе, а владельцу там
# нужен только сам клиент, не веб-интерфейс OpenWrt. Проверяем по каталогу
# меню, а не по имени пакета в списке: он один и тот же для luci-base и
# luci-light, а каталог -- то, во что реально пишет apk и что реально читает
# LuCI при сборке меню.
#
# ЛОВУШКА С КЕШЕМ МЕНЮ, обе найдены живьём в тот же день: (1) LuCI держит
# посчитанное дерево меню в /tmp/luci-indexcache.*.json и не видит новый
# пункт, пока файл не пересобран; (2) список прав (ACL) для уже открытой
# сессии браузера посчитан ПРИ ВХОДЕ и не подхватывает новые acl.d/*.json на
# лету. Поэтому мало положить файлы -- нужно снести кеш меню и перезапустить
# rpcd, а владельцу отдельно сказать про перезаход в LuCI (это уже не может
# сделать скрипт -- решает сессия в чужом браузере).
install_openwrt_luci_app() {
	[ -d /usr/share/luci/menu.d ] || return 0
	command -v apk >/dev/null 2>&1 || return 0
	if apk update >/dev/null 2>&1 && apk add luci-app-meridian >/dev/null 2>&1; then
		rm -f /tmp/luci-indexcache* /tmp/luci-modulecache-* 2>/dev/null
		command -v /etc/init.d/rpcd >/dev/null 2>&1 && /etc/init.d/rpcd restart >/dev/null 2>&1
		say "пункт «Меридиан» добавлен в LuCI (Службы -> Меридиан) -- выйдите из веб-панели OpenWrt и зайдите заново, чтобы он появился"
	else
		say "ВНИМАНИЕ: не удалось поставить luci-app-meridian -- панель работает и без пункта меню, доступна на порту 8090 напрямую"
	fi
}

# setup_openwrt_opkg_feed -- ВТОРОЙ фид, для СТАРОГО OpenWrt: там, где apk ещё
# нет, стоит opkg (текстовый индекс Packages, формат .ipk). Владелец
# 15.09.2026, дословно: "под более старые openwrt например 24 нужно ещё opkg
# собрать под openwrt роутеры обязательно".
#
# ТОЛЬКО КОГДА apk ОТСУТСТВУЕТ. Роутер владельца (SNAPSHOT r36216) уже на apk
# -- ему хватает setup_openwrt_apk_feed выше, этот фид ему не нужен и не
# писался бы поверх. На более старых прошивках (24.10 и раньше) apk ещё нет
# вовсе, opkg -- единственный менеджер, и именно туда идёт эта функция.
#
# ФОРМАТ .ipk И ПОВЕДЕНИЕ opkg ИЗМЕРЕНЫ, А НЕ ВЗЯТЫ ПО ПАМЯТИ (15.09.2026):
# настоящий пакет с downloads.openwrt.org распакован и сверен байт в байт
# (это НЕ ar-архив, как классический ipkg, — простой tar.gz с debian-binary/
# control.tar.gz/data.tar.gz внутри), а установка целиком (update, install,
# list-installed, remove) прогнана живым opkg 0.1.8, собранным из исходников,
# через настоящий HTTP-адрес фида -- не файловый путь, не гадание.
#
# НЕ ПРОВЕРЕНО (честно, а не "наверное сработает"): включена ли проверка
# подписи (check_signature) в /etc/opkg.conf на реальной прошивке 24.x --
# узнать это из исходников не вышло (GitHub-раздачи с исходным деревом
# OpenWrt из этой среды недоступны без отдельного токена). Если ОНА включена
# глобально, у нашего фида нет подписи, и `opkg update` для него откажет
# читаемой ошибкой про подпись -- это ЛЕЧИТСЯ (нужен свой usign-ключ и
# Packages.sig, отдельная задача), но не выглядит как "фид сломан": сама
# строка добавится и заработает у всех, кому подпись не проверяется, а
# отказавшим будет понятно, что чинить.
setup_openwrt_opkg_feed() {
	command -v opkg >/dev/null 2>&1 || return 0
	command -v apk >/dev/null 2>&1 && return 0
	[ -n "$ARCH" ] || return 0
	OPKG_ETC="${QWDTT_OPKG_ETC:-/etc/opkg}"
	FEED_URL="https://feed.meridianvpn.org/opkg/$ARCH"
	mkdir -p "$OPKG_ETC"
	LINE="src/gz meridian $FEED_URL"
	# customfeeds.conf может уже содержать чужие строки (правило "не трогать
	# чужое") -- заменяем ТОЛЬКО строку с нашим именем "meridian", остальное
	# не пишем и не переставляем.
	if [ -f "$OPKG_ETC/customfeeds.conf" ] && grep -q '^src/gz meridian ' "$OPKG_ETC/customfeeds.conf" 2>/dev/null; then
		if ! grep -qxF "$LINE" "$OPKG_ETC/customfeeds.conf" 2>/dev/null; then
			grep -v '^src/gz meridian ' "$OPKG_ETC/customfeeds.conf" > "$OPKG_ETC/customfeeds.conf.new" 2>/dev/null
			echo "$LINE" >> "$OPKG_ETC/customfeeds.conf.new"
			mv -f "$OPKG_ETC/customfeeds.conf.new" "$OPKG_ETC/customfeeds.conf"
		fi
	else
		echo "$LINE" >> "$OPKG_ETC/customfeeds.conf"
	fi
	say "фид «Меридиан» (opkg) добавлен: opkg update && opkg install meridian-web -- если update откажет ошибкой про подпись, это отдельная известная задача (подпись фида), не поломка установки"
}

# dist_name — БОЕВОЕ имя файла для ЭТОЙ платформы.
#
# ИМЯ ЛАТИНИЦЕЙ, И ЭТО НЕ ВКУСОВЩИНА: dash и ash (busybox) не принимают
# кириллицу в имени функции — `Syntax error: Bad function name`, весь скрипт
# не разбирается целиком. Та же грабля, что с кириллицей в именах переменных,
# на которой мы горели трижды; здесь она ломает не вывод, а разбор.
#
# Клиент для нативного OpenWrt — ОТДЕЛЬНЫЙ файл, а не тот же самый: замер
# 12.09.2026 показал разные суммы и размеры (cce4e1e8/4128476 против
# 11ed28c5/4139328). Скачать парковое имя на OpenWrt значит принести чужую
# сборку МОЛЧА И С ВЕРНОЙ СУММОЙ: она сойдётся с SHA256SUMS, ELF пройдёт, и
# роутер начнёт работать не тем ядром.
# verfile_klienta — имя файла версии клиента в раздаче: у OpenWrt свой (VERSION_CLIENT_OPENWRT), у остальных VERSION_CLIENT.
verfile_klienta() {
	if [ "${PLATFORM:-}" = "openwrt" ]; then echo "VERSION_CLIENT_OPENWRT"; else echo "VERSION_CLIENT"; fi
}
# klient_versiya_fakt — то, что установленный клиент называет сам (`-version`); пусто, если программы нет или не ответила.
# Запись в конфиг идёт по ФАКТУ: номер из раздачи может не совпасть с тем, что реально лёг на роутер (17.10.2026: на OpenWrt
# брался VERSION_CLIENT парка, а у OpenWrt своя версия).
klient_versiya_fakt() {
	[ -x "$BIN_PATH" ] || return 0
	_kvf=$(run_limited 10 "$BIN_PATH" -version < /dev/null 2>/dev/null | head -n 1 | tr -d '\r\n ' || true)
	case "$_kvf" in [0-9]*.[0-9]*) printf '%s' "$_kvf" ;; esac
	return 0
}

dist_name() { # dist_name <база> -> база или база-openwrt
	if [ "${PLATFORM:-}" = "openwrt" ]; then
		echo "$1-openwrt"
	else
		echo "$1"
	fi
}

download_bin() {
	if [ -z "${MERIDIAN_BEFORE_CLIENT:-}" ]; then meridian_client_preflight; fi
	FILE=$(dist_name "qwdtt-$ARCH")
	SCRIPT_DIR=$(dirname "$0")
	# ЛОКАЛЬНЫЙ ФАЙЛ БЕРЁТСЯ ТОЛЬКО ПО СУММЕ ИЗ РАЗДАЧИ.
	#
	# До 13.09.2026 эта ветка проверяла ELF по четырём байтам и ничего больше:
	# обрывок длиннее четырёх байт с шапкой ELF проходил, подменённый файл с той
	# же шапкой проходил тоже. Ветка скачивания рядом требует размер, ELF и сумму
	# (правило 19) — сторож стоял у одной двери из двух (правило 43).
	#
	# И срабатывала она ПО СОВПАДЕНИЮ ИМЕНИ, молча. `qwdtt-ctl repair` кладёт
	# install.sh в /tmp/qwdtt-run — каталог, где по карте размещения живут
	# тестовые кандидаты; оставшийся там qwdtt-<арх> от прошлого прогона
	# ставился вместо свежего. Ни ошибки, ни строки в журнале — это и есть
	# «поставил заново, а версия старая» (правило 33).
	#
	# СВЕРЯЕМСЯ С РАЗДАЧЕЙ, А НЕ С МАНИФЕСТОМ РЯДОМ. Первая редакция этой
	# починки брала SHA256SUMS из того же каталога — и прогон сразу нашёл дыру:
	# обрывок вместе с посчитанным по нему же манифестом самосогласован, сумма
	# сходится, файл уезжает в /opt/bin. Это сверка вещи с самой собой
	# (правило 36), и ровно про это уже написано ниже, в месте про эталон движка:
	# «SHA256SUMS раздачи. Никогда — от файла, который просто лежит».
	#
	# Ветку не убираю: установка из каталога с заранее принесёнными файлами — это
	# рабочий случай, и она экономит скачивание многомегабайтного ядра. Платим за
	# это скачиванием крошечного SHA256SUMS. Нет сети или нет строки в манифесте
	# раздачи — локальный файл НЕ берём и идём обычным путём, где сверка есть.
	LOKALNO=""
	if [ -f "$SCRIPT_DIR/$FILE" ]; then
		say "Рядом со скриптом лежит $FILE — проверяю по сумме из раздачи, можно ли его взять"
		LOKALNO=1
		if ! command -v sha256sum >/dev/null 2>&1; then
			say "  нечем посчитать сумму (нет sha256sum) — локальный файл НЕ БЕРУ, качаю из раздачи"
			LOKALNO=""
		else
			L_SUMS="$INSTALL_DIR/.SHA256SUMS.lok.$$"
			L_WANT=""
			for base in $BASE_URLS; do
				if dl "$L_SUMS" "$base/SHA256SUMS" 2>/dev/null; then
					L_WANT=$(awk -v n="$FILE" '$2 == n {print $1}' "$L_SUMS" 2>/dev/null | head -1)
					[ -n "$L_WANT" ] && { say "  манифест раздачи взят с $base"; break; }
				fi
				rm -f "$L_SUMS" 2>/dev/null || true
			done
			rm -f "$L_SUMS" 2>/dev/null || true
			if [ -z "$L_WANT" ]; then
				say "  сумму $FILE у раздачи не спросить (нет сети или нет строки в SHA256SUMS)"
				say "  локальный файл НЕ БЕРУ: сверять его с манифестом рядом — это сверка вещи с самой собой"
				LOKALNO=""
			else
				L_HAVE=$(sha256sum "$SCRIPT_DIR/$FILE" | awk '{print $1}')
				if [ "$L_WANT" != "$L_HAVE" ]; then
					say "  сумма локального $FILE НЕ совпала с раздачей — НЕ БЕРУ его, качаю"
					say "    лежит рядом: $(echo "$L_HAVE" | cut -c1-16)"
					say "    в раздаче:   $(echo "$L_WANT" | cut -c1-16)"
					LOKALNO=""
				else
					say "  сумма совпала с раздачей ($(echo "$L_HAVE" | cut -c1-16))"
					# Сумма подтверждена манифестом раздачи — значит эталон движка
					# и прочие отпечатки записывать можно (см. FETCH_VERIFIED).
					FETCH_VERIFIED=1
				fi
			fi
		fi
	fi
	if [ -n "$LOKALNO" ]; then
		say "Беру бинарь локально: $SCRIPT_DIR/$FILE"
		TMPF="$INSTALL_DIR/.qwdtt.incoming"
		cp "$SCRIPT_DIR/$FILE" "$TMPF" || die "Не скопировать локальный бинарь в $INSTALL_DIR (место?)"
		head -c 4 "$TMPF" | grep -q "ELF" || { rm -f "$TMPF"; die "Локальный файл не ELF"; }
		mv -f "$TMPF" "$BIN_PATH" || { rm -f "$TMPF"; die "Не подменить $BIN_PATH"; }
		chmod +x "$BIN_PATH"
	else
		say "Скачиваю $FILE (проверю размер, ELF и сумму)..."
		note_created "$BIN_PATH"
		fetch_to_target "$FILE" "$BIN_PATH" 1000000 || die "Не установить $FILE"
	fi
	# Архитектуру проверяем ЗАПУСКОМ, а не доверием к определению: неверная догадка
	# иначе всплыла бы только при старте службы, уже без человека рядом.
	if ! binary_runs "$BIN_PATH"; then
		die "Скачанный бинарь не запускается на этом железе — определение архитектуры ($ARCH) неверно. Поставь явно: ARCH_OVERRIDE=<mipsle|mips|armv7|arm64|x86|x86_64|mips64> sh install.sh"
	fi
	say "Бинарь установлен и запускается: $BIN_PATH"
	MERIDIAN_INSTALLED_CLIENT=$(klient_versiya_fakt)
	meridian_release_previous
	# Синхронизируем meridian-kmod-client и строку 2 v3-installed на роутерах с режимом ядра v3.
	if [ "${PLATFORM:-}" = "entware" ] && [ -f /opt/var/lib/meridian-kmod/v3-installed ] && [ -f "$BIN_PATH" ]; then
		if cp -f "$BIN_PATH" /opt/bin/meridian-kmod-client.new 2>/dev/null; then
			chmod 755 /opt/bin/meridian-kmod-client.new 2>/dev/null || true
			if mv -f /opt/bin/meridian-kmod-client.new /opt/bin/meridian-kmod-client 2>/dev/null; then
				_v3_sha=$(sha256sum /opt/bin/meridian-kmod-client 2>/dev/null | awk '{print $1}')
				if [ -n "$_v3_sha" ]; then
					awk -v s="$_v3_sha" 'NR==2{print s; next} {print}' /opt/var/lib/meridian-kmod/v3-installed > /opt/var/lib/meridian-kmod/v3-installed.new 2>/dev/null && \
						mv -f /opt/var/lib/meridian-kmod/v3-installed.new /opt/var/lib/meridian-kmod/v3-installed 2>/dev/null || rm -f /opt/var/lib/meridian-kmod/v3-installed.new 2>/dev/null
				fi
			else
				rm -f /opt/bin/meridian-kmod-client.new 2>/dev/null || true
			fi
		fi
	fi
	# ВЕРСИЯ ПИШЕТСЯ ПО ФАКТУ УСТАНОВЛЕННОГО ФАЙЛА, а не по факту скачивания.
	# Зовём ЗДЕСЬ — после проверки запуском, — и только для уже существующего
	# конфига; свежую установку напишет setup_config ниже.
	note_client_ver_after_install
}

# set_conf_val — заменить или добавить ключ в конфиге. Схема взята из qwdtt-ctl,
# где она уже пережила BusyBox: без `sed -i` (ключ есть не в каждой сборке, а
# неудача правки выглядит как «команда прошла»), через временный файл и mv.
set_conf_val() { # ключ значение
	[ -f "$CONF_FILE" ] || return 1
	case "$1" in ''|*[!A-Z0-9_]*) return 1 ;; esac
	_sc_nl='
'
	_sc_cr=$(printf '\r')
	case "$2" in
		*"$_sc_nl"*|*"$_sc_cr"*|*'"'*|*'$'*|*'`'*|*'\'*)
			echo "НЕДОПУСТИМОЕ значение для $1" >&2
			return 1 ;;
	esac
	# 26.10.2026: qwdtt.conf стал симлинком на meridian.conf. `mv` поверх симлинка
	# заменил бы сам симлинк обычным файлом (два разных файла). Идём до настоящего
	# файла и заменяем его; сам симлинк остаётся. Цепочка не длиннее 5 звеньев.
	_rt="$CONF_FILE"; _rn=0
	while [ -L "$_rt" ] && [ "$_rn" -lt 5 ]; do
		_rl=$(readlink "$_rt" 2>/dev/null); [ -n "$_rl" ] || break
		case "$_rl" in /*) _rt="$_rl" ;; *) _rt="${_rt%/*}/$_rl" ;; esac
		_rn=$((_rn + 1))
	done
	if grep -q "^$1=" "$CONF_FILE" 2>/dev/null; then
		_scv_tmp="$_rt.tmp.$$"
		: > "$_scv_tmp" 2>/dev/null
		chmod 600 "$_scv_tmp" 2>/dev/null
		if SC_KEY="$1" SC_VAL="$2" awk '
			BEGIN { k = ENVIRON["SC_KEY"]; v = ENVIRON["SC_VAL"]; prefix = k "="; plen = length(prefix) }
			substr($0, 1, plen) == prefix { print k "=\"" v "\""; next }
			{ print }
		' "$CONF_FILE" > "$_scv_tmp" 2>/dev/null && [ -s "$_scv_tmp" ]; then
			mv -f "$_scv_tmp" "$_rt" || { rm -f "$_scv_tmp"; return 1; }
			chmod 600 "$_rt" 2>/dev/null
		else
			rm -f "$_scv_tmp"; return 1
		fi
	else
		if [ -s "$_rt" ] && [ -n "$(tail -c 1 "$_rt" 2>/dev/null)" ]; then
			printf '\n' >> "$_rt" || return 1
		fi
		printf '%s="%s"\n' "$1" "$2" >> "$_rt" || return 1
		chmod 600 "$_rt" 2>/dev/null
	fi
}

# note_client_ver_after_install — записать CLIENT_VER в УЖЕ СУЩЕСТВУЮЩИЙ конфиг.
#
# Зачем отдельно от setup_config. При повторном запуске установщика на роутере,
# где конфиг уже есть, setup_config выходит первой же строкой («конфиг уже
# есть»), а download_bin бинарь МЕНЯЕТ. Получалось: файл новый, запись старая —
# роутер сообщал версию, которой на нём давно нет.
#
# Нашёл КОТ 1 29.08.2026, замерив сумму ядра на живом роутере. Место он указал
# другое (строки 518–531 в setup_config), но симптом описал точно, и второй
# перекос — этот — нашёлся при проверке его отчёта.
#
# ЗАПИСЬ ПРОВЕРЯЕТСЯ ЧТЕНИЕМ, а не кодом возврата (правило 19: смотреть
# результат записи, а не то, что команда «прошла»). Не сумели узнать версию —
# НЕ ПИШЕМ НИЧЕГО: неверный номер хуже отсутствующего, потому что выглядит
# ответом.
note_client_ver_after_install() {
	[ -f "$CONF_FILE" ] || return 0
	_ncv="$MERIDIAN_INSTALLED_CLIENT"
	if [ -z "$_ncv" ]; then
		for _ncvbase in $BASE_URLS; do
			_ncv=$(dl - "$_ncvbase/$(verfile_klienta)" 2>/dev/null | head -c 30 | tr -d '\n\r')
			[ -n "$_ncv" ] && break
		done
	fi
	_ncv_f=$(klient_versiya_fakt)
	if [ -n "$_ncv_f" ]; then
		[ "$_ncv_f" = "$_ncv" ] || [ -z "$_ncv" ] || say "версия в раздаче $_ncv, а установленный клиент называет $_ncv_f — пишу ту, что называет клиент"
		_ncv="$_ncv_f"
	fi
	if [ -z "$_ncv" ]; then
		say "ВНИМАНИЕ: версию клиента узнать не удалось — CLIENT_VER оставлен прежним (лучше старый номер, чем выдуманный)"
		return 0
	fi
	if ! set_conf_val CLIENT_VER "$_ncv"; then
		say "ВНИМАНИЕ: не удалось записать CLIENT_VER=$_ncv в $CONF_FILE"
		return 0
	fi
	# СВЕРКА ЗАПИСАННОГО. Мутацией не покрыта, и это записано честно: она
	# выполняется только когда set_conf_val вернул успех, а тогда значение
	# всегда на месте — входа, на котором она отличала бы исправное от
	# сломанного, придумать не удалось (30.08.2026). Оставлена как защита по
	# правилу 19: смотреть результат записи, а не код возврата. Если такой вход
	# найдётся — здесь появится проверка.
	_ncv_got=$(grep "^CLIENT_VER=" "$CONF_FILE" 2>/dev/null | head -1 | cut -d\" -f2)
	if [ "$_ncv_got" != "$_ncv" ]; then
		say "ВНИМАНИЕ: CLIENT_VER записан неверно (в файле «$_ncv_got», ожидалось «$_ncv»)"
		return 0
	fi
	say "CLIENT_VER обновлён по факту установленного ядра: $_ncv"
}

# 12.10.2026, владелец: «научи установщик создавать подключение «Meridian» сам». Только Keenetic (Entware) и только
# ЧИСТАЯ установка (конфиг пишется заново; у уже стоящих роутеров ничего не меняем). Если в прошивке подключения
# OpkgTun0 ещё нет, туннель называем opkgtun0 — под этим именем прошивка его подхватывает; само подключение создаётся
# позже (opkgtun_sozdat), когда туннель получит адрес. ndmc зовём с пустым LD_LIBRARY_PATH: с библиотеками Entware он падает.
OPKGTUN_HOCHU=0
# $1 = tiho — повтор из opkgtun_dobor: причины пропуска второй раз не повторяем.
opkgtun_vybor() {
	_ov_q="${1:-}"
	[ "$PLATFORM" = "entware" ] || return 0
	command -v ndmc >/dev/null 2>&1 || return 0
	LD_LIBRARY_PATH= ndmc -c "show version" 2>&1 | grep -q "release" || { [ -n "$_ov_q" ] || say "подключение «Meridian» в прошивке: ndmc не ответил — не создаю (позже: meridian-ctl opkgtun ensure --wait 120)"; return 0; }
	# Без -T: на BusyBox без этого ключа wget падает по сигналу (см. DL выше) и роняет установщик молча.
	_ov_r=$(wget -qO- http://localhost:79/rci/show/interface/OpkgTun0 2>/dev/null) || _ov_r=""
	case "$_ov_r" in
		*'"id": "OpkgTun0"'*)
			# 15.10.2026: подключение осталось от прежней установки (прошивка хранит его в своих настройках). Если оно
			# НАШЕ («Meridian») — туннель обязан называться opkgtun0, иначе подключение и туннель не склеятся.
			case "$_ov_r" in *'"description": "Meridian"'*)
				if ! grep -q '^RAW_TUN=' "$CONF_FILE" 2>/dev/null; then
					echo 'RAW_TUN="opkgtun0"' >> "$CONF_FILE" || return 0
					OPKGTUN_HOCHU=1
					[ -n "$_ov_q" ] || say "подключение «Meridian» в прошивке осталось от прежней установки — туннель назван opkgtun0, дополню подключение"
					return 0
				fi ;;
			esac
			[ -n "$_ov_q" ] || say "подключение OpkgTun0 в прошивке уже есть — не трогаю"; return 0 ;;
	esac
	if grep -q '^RAW_TUN=' "$CONF_FILE" 2>/dev/null; then
		# Имя уже задано. Если это opkgtun0, а подключения в прошивке нет — создать его всё равно нужно.
		if grep -q '^RAW_TUN="*opkgtun0"*$' "$CONF_FILE" 2>/dev/null; then OPKGTUN_HOCHU=1
		else [ -n "$_ov_q" ] || say "имя туннеля уже задано в конфиге (RAW_TUN) — подключение прошивки не создаю"; fi
		return 0
	fi
	echo 'RAW_TUN="opkgtun0"' >> "$CONF_FILE" || return 0
	OPKGTUN_HOCHU=1
	say "подключения «Meridian» в прошивке нет: туннель назван opkgtun0, подключение создам, когда туннель поднимется"
}
# Поздний повтор выбора (в конце установки): RAW_TUN мог не записаться или пропасть после записи конфига. Туннель уже
# запущен под прежним именем — перезапускаем, чтобы он взял opkgtun0.
opkgtun_dobor() {
	grep -q '^RAW_TUN=' "$CONF_FILE" 2>/dev/null && return 1
	opkgtun_vybor tiho
	[ "$OPKGTUN_HOCHU" = 1 ] || return 1
	say "подключения «Meridian» в прошивке нет, имя туннеля не было записано — записал opkgtun0, перезапускаю туннель"
	if [ -f "${HELP:-$INSTALL_DIR/meridian-ctl}" ]; then
		sh "${HELP:-$INSTALL_DIR/meridian-ctl}" restart >/dev/null 2>&1 || true
		klient_snimok_obnovit
	fi
	return 0
}
opkgtun_sozdat() {
	[ "$OPKGTUN_HOCHU" = 1 ] || opkgtun_dobor || return 0
	[ -f "${HELP:-$INSTALL_DIR/meridian-ctl}" ] || { say "подключение «Meridian»: хелпера meridian-ctl нет — создайте позже: meridian-ctl opkgtun ensure --wait 120"; return 0; }
	( sh "${HELP:-$INSTALL_DIR/meridian-ctl}" opkgtun ensure --wait 20 >/dev/null 2>&1 & ) 2>/dev/null
	say "подключение «Meridian» в прошивке создаю в фоне: сразу, без адреса, адрес допишется, когда туннель подключится (итог: meridian-ctl log)"
}

# klyuch_pri_nalichnom_konfige — настройки на роутере уже есть, ключ в них не меняем, но исход проверки называем всё равно
# (5.64, 17.10.2026: клиент на OpenWrt не увидел строки «Ключ принят…» — установщик выходил из setup_config первой же
# строкой, и ни ввод ключа, ни его проверка не происходили). Ключ из окружения, отличный от записанного, НЕ применяется —
# и об этом сказано прямо, а не молчанием. Негодный ключ здесь установку не останавливает: настройки не трогаются.
meridian_vzyat_ssylki() {
    SV_VK=""; SV_DION=""
    # Заполняем только после подтверждения действующего ключа, включая пробный.
    case "$KLYUCH_OTVET" in *'"status":"answered"'*) ;; *) return 1;; esac
    case "$KLYUCH_OTVET" in *'"verdict":"ok"'*) ;; *) return 1;; esac
    case "$KLYUCH_OTVET" in *'"trial":false'*|*'"trial":true'*) ;; *) return 1;; esac
    case "$PASSWORD" in ""|*[!A-Za-z0-9_-]*) return 1;; esac
    case "$DEVICE_ID" in ""|*[!A-Za-z0-9_-]*) return 1;; esac
    _rv_body="{\"key\":\"$PASSWORD\",\"device_id\":\"$DEVICE_ID\"}"
    [ -n "${MERIDIAN_RELAY_LINKS_URL:-$MERIDIAN_API_BASE}" ] || return 1
    _rv_url="${MERIDIAN_RELAY_LINKS_URL:-$MERIDIAN_API_BASE/v1/relay-links?format=text}"
    _rv_out=$(meridian_api_request 20 "$_rv_url" "$_rv_body" 2>/dev/null) || return 1
    printf '%s\n' "$_rv_out" | awk '
      NR==1 && /^VK=([a-zA-Z0-9_-]+(,[a-zA-Z0-9_-]+)*)?$/ {v=1}
      NR==2 && /^DION=([a-zA-Z0-9_-]+(,[a-zA-Z0-9_-]+)*)?$/ {d=1}
      END{if(NR!=2||!v||!d)exit 1}' || return 1
    _rv_vk=$(printf '%s\n' "$_rv_out" | sed -n 's/^VK=//p')
    _rv_dion=$(printf '%s\n' "$_rv_out" | sed -n 's/^DION=//p')
    case "$_rv_vk,$_rv_dion" in *[!A-Za-z0-9_,-]*) return 1;; esac
    [ "$(printf '%s\n' "$_rv_out" | wc -l | tr -d ' ')" = 2 ] || return 1
    SV_VK="$_rv_vk"; SV_DION="$_rv_dion"
    return 0
}


# Restore only missing DION settings. Never source the subscriber configuration.
meridian_missing_rooms() (
    f=$(readlink -f "$CONF_FILE") || exit 1
    base=$(readlink -f "$CONF_DIR") || exit 1
    case "$f" in "$base/meridian.conf"|"$base/qwdtt.conf") ;; *) exit 1;; esac
    [ -f "$f" ] && [ ! -L "$f" ] || exit 1
    before=$(sha256sum "$f" | awk 'NR==1{print $1}')
    [ -n "$before" ] || exit 1
    awk '
      /^[ \t]*(export[ \t]+)?DION[ \t]*=/ { if (++n>1 || !/^DION=("")?$/) exit 1 }
      /^[ \t]*(export[ \t]+)?PASSWORD[ \t]*=/ {if (++p>1 || !/^PASSWORD="[a-zA-Z0-9_-]+"$/) exit 1}
      /^[ \t]*(export[ \t]+)?DEVICE_ID[ \t]*=/ {if (++d>1 || !/^DEVICE_ID="[a-zA-Z0-9_-]+"$/) exit 1}
      END{if(p!=1||d!=1)exit 1}' "$f" || exit 1
    [ "$(sed -n 's/^PASSWORD="\(.*\)"$/\1/p' "$f")" = "$PASSWORD" ] &&
    [ "$(sed -n 's/^DEVICE_ID="\(.*\)"$/\1/p' "$f")" = "$DEVICE_ID" ] || exit 1
    [ "$(klyuch_pole bound)" = this ] || exit 1
    meridian_vzyat_ssylki && [ -n "$SV_DION" ] || exit 1
    umask 077
    tmp=$(mktemp "$base/.rooms.XXXXXX") || exit 1
    trap 'rm -f "$tmp"' EXIT
    trap 'exit 1' HUP INT TERM
    printf '%s\n' "$SV_DION" | awk 'NR==1{rooms=$0;next} /^DION=/{print "DION=\"" rooms "\"";done=1;next} {print} END{if(!done) print "DION=\"" rooms "\""}' - "$f" >"$tmp" &&
    chmod 600 "$tmp" && [ "$(readlink -f "$CONF_FILE")" = "$f" ] &&
    [ "$(sha256sum "$f" | awk 'NR==1{print $1}')" = "$before" ] &&
    mv -f "$tmp" "$f" || exit 1
)


klyuch_pri_nalichnom_konfige() {
	_kn_k=$(sed -n 's/^PASSWORD="\(.*\)"$/\1/p' "$CONF_FILE" 2>/dev/null | head -n 1 || true)
	_kn_d=$(sed -n 's/^DEVICE_ID="\(.*\)"$/\1/p' "$CONF_FILE" 2>/dev/null | head -n 1 || true)
	_kn_v="${PASSWORD:-${VSHITO_PASSWORD:-}}"
	if [ -n "$_kn_v" ] && [ "$_kn_v" != "$_kn_k" ]; then
		etap "ВНИМАНИЕ: введённый ключ НЕ применён — на роутере уже есть настройки с другим ключом. Заменить ключ: запустите установку с RECONFIG=1 (RECONFIG=1 sh install.sh) или смените его в панели."
	fi
	_kn_sp="${PASSWORD:-}"; _kn_sd="${DEVICE_ID:-}"
	PASSWORD="$_kn_k"; DEVICE_ID="$_kn_d"
	if [ -z "$PASSWORD" ]; then
		etap "Ошибка: в готовых настройках нет ключа. Настройки не менялись, установка продолжается; ключ можно задать в панели или запустить установку с RECONFIG=1."
	elif ! klyuch_proverit; then
		etap "Ошибка: $KLYUCH_POCHEMU"
		etap "  Настройки не менялись, установка продолжается; ключ можно сменить в панели или запустить установку с RECONFIG=1."
	elif grep -Eq '^DION="[^"]+"$' "$CONF_FILE"; then
		etap "DION: оставлены сохранённые комнаты."
	elif meridian_missing_rooms; then
		etap "DION: комнаты получены и сохранены. Подключение проверяется отдельно."
	else
		etap "DION: загрузка комнат не подтверждена. Настройки сохранены."
	fi
	if grep -Eq '^TRANSPORT="?(tcp|direct)"?$' "$CONF_FILE"; then
		etap "Ручной режим отключает резерв. Для автоматического выбора выполните meridian-ctl transport auto."
	fi
	PASSWORD="$_kn_sp"; DEVICE_ID="$_kn_sd"
	return 0
}

setup_config() {
	if [ -f "$CONF_FILE" ] && [ -z "${RECONFIG:-}" ]; then
		say "Конфиг уже есть (перезаписать: RECONFIG=1 sh install.sh)"
		# При обновлении всегда обновляем адреса выведенных входов и подтягиваем свежий PEER из API,
		# не трогая ключ, DEVICE_ID, комнаты и пользовательские настройки.
		if grep -Eq '^(PEER|RAW_PEER)=.*(62\.76\.231\.231|31\.76\.11\.41)' "$CONF_FILE" 2>/dev/null; then
			_pr_rt="$CONF_FILE"; _pr_rn=0
			while [ -L "$_pr_rt" ] && [ "$_pr_rn" -lt 5 ]; do
				_pr_rl=$(readlink "$_pr_rt" 2>/dev/null); [ -n "$_pr_rl" ] || break
				case "$_pr_rl" in /*) _pr_rt="$_pr_rl" ;; *) _pr_rt="${_pr_rt%/*}/$_pr_rl" ;; esac
				_pr_rn=$((_pr_rn + 1))
			done
			_pr_tmp="$_pr_rt.tmp.$$"
			: > "$_pr_tmp" 2>/dev/null
			chmod 600 "$_pr_tmp" 2>/dev/null
			if awk '
				/^(PEER|RAW_PEER)=/ { gsub(/62\.76\.231\.231|31\.76\.11\.41/, "31.77.8.233") }
				{ print }
			' "$CONF_FILE" > "$_pr_tmp" 2>/dev/null && [ -s "$_pr_tmp" ]; then
				mv -f "$_pr_tmp" "$_pr_rt" && chmod 600 "$_pr_rt" 2>/dev/null && \
					etap "Вход обновлён: выведенный адрес заменён на 31.77.8.233" || rm -f "$_pr_tmp"
			else
				rm -f "$_pr_tmp"
			fi
		fi
		klyuch_pri_nalichnom_konfige
		if [ -x /opt/bin/meridian-ctl ]; then
			/opt/bin/meridian-ctl peer refresh --force >/dev/null 2>&1 || true
		fi
		return
	fi
	# Источник каждого значения запоминаем ДО подстановки: после неё «пришло из
	# окружения» и «пришло из шапки» неразличимы, а именно это и надо сказать
	# человеку, когда он потом спросит «почему не тот пароль».
	if [ -n "${PEER:-}" ];      then _ist_peer=окружение
	elif [ -n "${VSHITO_PEER:-}" ]; then _ist_peer="вписан в install.sh"
	else _ist_peer="умолчание установщика"; fi
	if [ -n "${PASSWORD:-}" ];  then _ist_pass=окружение
	elif [ -n "${VSHITO_PASSWORD:-}" ]; then _ist_pass="вписан в install.sh"
	else _ist_pass="спрошен у человека"; fi
	if [ -n "${VK_HASHES:-}" ]; then _ist_vk=окружение
	elif [ -n "${VSHITO_VK_HASHES:-}" ]; then _ist_vk="вписаны в install.sh"
	else _ist_vk="спрошены у человека"; fi

	# Приоритет: окружение -> вписанное в шапку -> умолчание/вопрос.
	# Через `:-`, а не `-`: пустая строка в шапке означает «не задано», а не
	# «задано пустым». Разница видна на PEER: с `-` пустой VSHITO_PEER затёр бы
	# боевое умолчание, и клиент получил бы конфиг без адреса сервера —
	# установка «успешна», туннель не поднимается никогда.
	_def_gateway=31.77.8.233:56000
	PEER="${PEER:-${VSHITO_PEER:-$_def_gateway}}"
	PASSWORD="${PASSWORD:-${VSHITO_PASSWORD:-}}"
	VK_HASHES="${VK_HASHES:-${VSHITO_VK_HASHES:-}}"
	N="${N:-24}"; ANON_PATH="${ANON_PATH:-vkcalls}"
	DELAY_MIN="${DELAY_MIN:-1}"
# 15.10.2026 (владелец: «после переустановки id не менялся, привязку к железу»).
# Раньше новый DEVICE_ID был случайным: стёрли /opt или переставили роутер заново — код другой, ключ на сервере
# остаётся привязан к прежнему, шлюз отвечает FATAL_BOUND_OTHER, пока ключ не отвяжут вручную. Теперь, если сохранённого
# кода нет, он считается из MAC роутера (хеш, сам MAC в код не попадает): та же железка даёт тот же код.
# Уже выданные случайные коды НЕ трогаем — сначала всегда берётся сохранённый.
meridian_hw_device_id() {
	_sn="${MERIDIAN_SYSNET:-/sys/class/net}"
	_mac=""
	for _n in br0 br-lan eth0 eth1 lan wan; do
		[ -r "$_sn/$_n/address" ] || continue
		_m=$(cat "$_sn/$_n/address" 2>/dev/null | tr 'A-F' 'a-f' | tr -d ' \r\n')
		case "$_m" in ""|00:00:00:00:00:00) continue ;; esac
		_mac="$_m"; break
	done
	if [ -z "$_mac" ]; then
		for _p in "$_sn"/*; do
			_n=${_p##*/}
			case "$_n" in lo|tun*|tap*|opkgtun*|meridian*|wg*|docker*|veth*|sit*|ip6*|gre*|ifb*|dummy*|bond*|teql*|ppp*|nlmon*|'*') continue ;; esac
			[ -r "$_p/address" ] || continue
			_m=$(cat "$_p/address" 2>/dev/null | tr 'A-F' 'a-f' | tr -d ' \r\n')
			case "$_m" in ""|00:00:00:00:00:00) continue ;; esac
			_mac="$_m"; break
		done
	fi
	[ -n "$_mac" ] || return 1
	_h=""
	if command -v sha256sum >/dev/null 2>&1; then
		_h=$(printf '%s' "meridian-device-v1:$_mac" | sha256sum 2>/dev/null | cut -c1-32)
	elif command -v md5sum >/dev/null 2>&1; then
		_h=$(printf '%s' "meridian-device-v1:$_mac" | md5sum 2>/dev/null | cut -c1-32)
	fi
	case "$_h" in *[!0-9a-f]*|"") return 1 ;; esac
	[ "$(printf '%s' "$_h" | wc -c | tr -d ' ')" = 32 ] || return 1
	printf '%s-%s-%s-%s-%s\n' "$(echo "$_h" | cut -c1-8)" "$(echo "$_h" | cut -c9-12)" "$(echo "$_h" | cut -c13-16)" "$(echo "$_h" | cut -c17-20)" "$(echo "$_h" | cut -c21-32)"
}
# meridian_hw_id — отпечаток железа для перепривязки ключа на сервере (20.10.2026, владелец: «привязку к железу»).
# 32 hex от sha256("meridian-hw-v1:<mac>") — другая соль, чем у DEVICE_ID, чтобы отпечаток не равнялся коду устройства.
# Клиент добавляет его в AUTH (hw=...), сервер запоминает при привязке и по нему узнаёт ту же железку после переустановки.
# Нет MAC или хеша — пусто (токена не будет, поведение прежнее). Сам MAC наружу не уходит.
meridian_hw_id() {
	_sn="${MERIDIAN_SYSNET:-/sys/class/net}"
	_mac=""
	for _n in br0 br-lan eth0 eth1 lan wan; do
		[ -r "$_sn/$_n/address" ] || continue
		_m=$(cat "$_sn/$_n/address" 2>/dev/null | tr 'A-F' 'a-f' | tr -d ' \r\n')
		case "$_m" in ""|00:00:00:00:00:00) continue ;; esac
		_mac="$_m"; break
	done
	if [ -z "$_mac" ]; then
		for _p in "$_sn"/*; do
			_n=${_p##*/}
			case "$_n" in lo|tun*|tap*|opkgtun*|meridian*|wg*|docker*|veth*|sit*|ip6*|gre*|ifb*|dummy*|bond*|teql*|ppp*|nlmon*|'*') continue ;; esac
			[ -r "$_p/address" ] || continue
			_m=$(cat "$_p/address" 2>/dev/null | tr 'A-F' 'a-f' | tr -d ' \r\n')
			case "$_m" in ""|00:00:00:00:00:00) continue ;; esac
			_mac="$_m"; break
		done
	fi
	[ -n "$_mac" ] || return 1
	_h=""
	if command -v sha256sum >/dev/null 2>&1; then
		_h=$(printf '%s' "meridian-hw-v1:$_mac" | sha256sum 2>/dev/null | cut -c1-32)
	elif command -v md5sum >/dev/null 2>&1; then
		_h=$(printf '%s' "meridian-hw-v1:$_mac" | md5sum 2>/dev/null | cut -c1-32)
	fi
	case "$_h" in *[!0-9a-f]*|"") return 1 ;; esac
	[ "$(printf '%s' "$_h" | wc -c | tr -d ' ')" = 32 ] || return 1
	printf '%s\n' "$_h"
}
	DEVICE_ID=""
	# Пытаемся переиспользовать уже известный DEVICE_ID, а не генерировать новый —
	# иначе сервер продолжит считать это подключение старым устройством и будет
	# отказывать в авторизации (FATAL_AUTH: пароль привязан к другому устройству)
	# до тех пор, пока пароль не отвяжут вручную. Источники по приоритету:
	# (1) отдельный маркер-файл DEVICE_ID_FILE — переживает даже полную
	#     перезапись qwdtt.conf (RECONFIG=1) или его случайную/внешнюю потерю;
	# (2) DEVICE_ID из старого qwdtt.conf, если сам файл конфига ещё цел.
	if [ -f "$DEVICE_ID_FILE" ]; then
		DEVICE_ID=$(cat "$DEVICE_ID_FILE" 2>/dev/null | tr -d '\n')
	fi
	if [ -z "$DEVICE_ID" ] && [ -f "$CONF_FILE" ]; then
		DEVICE_ID=$(grep '^DEVICE_ID=' "$CONF_FILE" 2>/dev/null | sed 's/^DEVICE_ID="\(.*\)"$/\1/')
	fi
	if [ -n "$DEVICE_ID" ]; then
		say "Найден существующий DEVICE_ID — переиспользую, привязка на сервере сохранится: $DEVICE_ID"
	else
		DEVICE_ID=$(meridian_hw_device_id 2>/dev/null) || DEVICE_ID=""
		[ -n "$DEVICE_ID" ] || DEVICE_ID=$(cat /proc/sys/kernel/random/uuid 2>/dev/null | tr -d '\n')
		[ -z "$DEVICE_ID" ] && DEVICE_ID="dev$(date +%s)$$"
		say "Сохранённого DEVICE_ID не найдено — создан новый (из железа роутера, после переустановки выйдет тот же): $DEVICE_ID"
	fi
	mkdir -p "$CONF_DIR" 2>/dev/null
	note_created "$DEVICE_ID_FILE"
	note_created "$CONF_FILE"
	echo "$DEVICE_ID" > "$DEVICE_ID_FILE" 2>/dev/null
	chmod 600 "$DEVICE_ID_FILE" 2>/dev/null
	# Отпечаток железа рядом с кодом устройства (клиент читает и шлёт серверу). Не получился — файл не пишем/не трогаем.
	_hw=$(meridian_hw_id 2>/dev/null) || _hw=""
	if [ -n "$_hw" ]; then
		note_created "$HW_ID_FILE"
		echo "$_hw" > "$HW_ID_FILE" 2>/dev/null
		chmod 600 "$HW_ID_FILE" 2>/dev/null
	fi
	# СПРАШИВАТЬ МОЖНО ТОЛЬКО ЖИВОГО ЧЕЛОВЕКА.
	#
	# `read` без терминала не ждёт — он читает конец файла и возвращает пустоту
	# мгновенно. Дальше установка падала бы на «Не заданы обязательные
	# параметры», и причина выглядела бы как «параметры не заданы», хотя на
	# самом деле их НЕ У КОГО СПРОСИТЬ. Это правило 47: подпись, называющая
	# причину вместо факта, отправляет разбор не туда. Разница важна: в первом
	# случае человек вписывает значение, во втором — меняет способ запуска.
	# ХЕШИ VK НЕ СПРАШИВАЕМ (04.10.2026, владелец): человек входит в панель без них и добавляет их там сам.
	# Спрашиваем только пароль туннеля.
	if [ -z "$PASSWORD" ]; then
		if [ ! -t 0 ]; then
			say "Нечего спросить: у установщика нет терминала (его запустили через конвейер или из другого скрипта)."
			say "Задай значения одним из двух способов:"
			say "  1) вписать в шапку install.sh строку VSHITO_PASSWORD;"
			say "  2) передать окружением:  PASSWORD='...' sh install.sh"
			die "Пароль не задан, а спросить некого"
		fi
	fi
	if [ -z "$PASSWORD" ]; then printf "Ключ (пароль туннеля): "; IFS= read -r PASSWORD || PASSWORD=""; fi
	# Проверка ключа ДО записи конфига (17.10.2026). Негодный — с терминалом даём ввести заново (всего 3 попытки),
	# без терминала — отказ: die снимает созданное в этот запуск, прежний конфиг не тронут.
	_kp=1
	while ! klyuch_proverit; do
		etap "Ошибка: $KLYUCH_POCHEMU"
		if [ "$_kp" -ge 3 ] || [ ! -t 0 ]; then
			KLYUCH_OTKAZ=1
			die "ключ не подходит для роутера: $KLYUCH_POCHEMU"
		fi
		_kp=$((_kp + 1))
		printf "Введите ключ ещё раз (попытка %s из 3): " "$_kp"
		IFS= read -r PASSWORD || PASSWORD=""
		_ist_pass="спрошен у человека"
	done
	# Дополняем пустой список и сохраняем ручные настройки.
	SV_VK=""; SV_DION="${DION:-}"
	if [ -f "$CONF_FILE" ]; then
		_rv_saved=$(sed -n 's/^VK_HASHES="\([^"]*\)"$/\1/p' "$CONF_FILE" | head -1)
		case "$_rv_saved" in *[!A-Za-z0-9_,-]*) _rv_saved="";; esac
		[ -n "$VK_HASHES" ] || VK_HASHES="$_rv_saved"
		_rv_saved=$(sed -n 's/^DION="\([^"]*\)"$/\1/p' "$CONF_FILE" | head -1)
		case "$_rv_saved" in *[!A-Za-z0-9_,:/?=\&-]*) _rv_saved="";; esac
		[ -n "$SV_DION" ] || SV_DION="$_rv_saved"
		if [ -z "$SV_DION" ] && meridian_vzyat_ssylki; then :; fi
	else
		_rv_manual_dion="$SV_DION"
		if meridian_vzyat_ssylki; then
			if [ -z "$VK_HASHES" ]; then VK_HASHES="$SV_VK"; _ist_vk="сервер"; fi
		fi
		[ -z "$_rv_manual_dion" ] || SV_DION="$_rv_manual_dion"
	fi
	# Пир отдельной строкой: он приходит из умолчания, и «пусто» здесь значит,
	# что кто-то стёр умолчание правкой, а не что человек забыл ответить.
	[ -n "$PEER" ] || die "Не задан адрес сервера (PEER). В раздаваемом установщике он стоит умолчанием — значит правка стёрла его"
	[ -n "$PASSWORD" ] || die "Не задан пароль туннеля"
	CLIENT_VER="$MERIDIAN_INSTALLED_CLIENT"
	if [ -z "$CLIENT_VER" ]; then
		for cvbase in $BASE_URLS; do
			CLIENT_VER=$(dl - "$cvbase/$(verfile_klienta)" 2>/dev/null | head -c 30 | tr -d '\n\r')
			[ -n "$CLIENT_VER" ] && break
		done
	fi
	_cv_f=$(klient_versiya_fakt)
	if [ -n "$_cv_f" ]; then
		[ "$_cv_f" = "$CLIENT_VER" ] || [ -z "$CLIENT_VER" ] || say "версия в раздаче $CLIENT_VER, а установленный клиент называет $_cv_f — пишу ту, что называет клиент"
		CLIENT_VER="$_cv_f"
	fi
	[ -z "$CLIENT_VER" ] && CLIENT_VER="1.0"
	# SCRIPTS_VER (05.10.2026): без него свежая панель считает версию скриптов «неизвестной» и вечно предлагает
	# «Обновить скрипты». Пишем версию раздачи, с которой ставили.
	SCRIPTS_VER=""
	for svbase in $BASE_URLS; do
		SCRIPTS_VER=$(dl - "$svbase/VERSION_SCRIPTS" 2>/dev/null | head -c 30 | tr -d '\n\r')
		[ -n "$SCRIPTS_VER" ] && break
	done
	# Ключ СМЕНИЛСЯ (RECONFIG=1 с другим ключом): в конце установки клиента нужно ПЕРЕЗАПУСТИТЬ (17.10.2026, клиент Tace:
	# установщик записал новый ключ и написал «Ключ принят», а работающий процесс продолжал со старым — `start` у уже
	# запущенной службы ничего не делает; на шлюзе шли «no matching key»).
	KLYUCH_SMENEN=0
	_sm_old=$(sed -n 's/^PASSWORD="\(.*\)"$/\1/p' "$CONF_FILE" 2>/dev/null | head -n 1 || true)
	if [ -f "$CONF_FILE" ] && [ -n "$_sm_old" ] && [ "$_sm_old" != "$PASSWORD" ]; then KLYUCH_SMENEN=1; fi
	_sm_old=""
	_sc_rt="$CONF_FILE"; _sc_rn=0
	while [ -L "$_sc_rt" ] && [ "$_sc_rn" -lt 5 ]; do
		_sc_rl=$(readlink "$_sc_rt" 2>/dev/null); [ -n "$_sc_rl" ] || break
		case "$_sc_rl" in /*) _sc_rt="$_sc_rl" ;; *) _sc_rt="${_sc_rt%/*}/$_sc_rl" ;; esac
		_sc_rn=$((_sc_rn + 1))
	done
	_sc_tmp="$_sc_rt.tmp.$$"
	: > "$_sc_tmp" 2>/dev/null
	chmod 600 "$_sc_tmp" 2>/dev/null
	if cat > "$_sc_tmp" <<EOF
PEER="$PEER"
PASSWORD="$PASSWORD"
VK_HASHES="$VK_HASHES"
DION="$SV_DION"
N="$N"
ANON_PATH="$ANON_PATH"
ARCH="$ARCH"
CLIENT_VER="$CLIENT_VER"
SCRIPTS_VER="$SCRIPTS_VER"
DELAY_MIN="$DELAY_MIN"
DEVICE_ID="$DEVICE_ID"
RELAY_PEER="138.124.78.252:56004"
EOF
	then
		[ -s "$_sc_tmp" ] || { rm -f "$_sc_tmp"; die "Не удалось записать конфиг $CONF_FILE (пустой временный файл)"; }
		mv -f "$_sc_tmp" "$_sc_rt" || { rm -f "$_sc_tmp"; die "Не удалось заменить конфиг $CONF_FILE"; }
		chmod 600 "$_sc_rt" 2>/dev/null
	else
		rm -f "$_sc_tmp"
		die "Не удалось записать конфиг $CONF_FILE"
	fi
	# RELAY_PEER (5.58): адрес шлюза резервного пути. Раньше его дописывал пробник первым запуском (значение то же,
	# что у пробника: <шлюз>:56004); пробник на чистую установку больше не ставится — пишем сразу.
	say "Конфиг сохранён: $CONF_FILE"
	if [ -n "$SV_DION" ]; then etap "DION: комнаты сохранены. Подключение проверяется отдельно."
	else etap "DION: комнаты не получены. Проверьте доступ к API и повторите установку с доступным интернетом."; fi
	opkgtun_vybor
	# ОТКУДА взялось каждое значение. Пароль и хеши не печатаем — только источник.
	say "  адрес сервера: $PEER ($_ist_peer)"
	say "  пароль:        задан ($_ist_pass)"
}

# is_openwrt_procd — procd-система (OpenWRT/LEDE)?
#
# ПРОВЕРЯЕТСЯ НАЛИЧИЕ /etc/rc.common, а не `command -v procd`. Именно на этом
# 17.08.2026 GL-MT3000 с OpenWrt 25.12.5 остался БЕЗ АВТОЗАПУСКА ВООБЩЕ: procd
# лежит в /sbin и в PATH установщика не попал, условие не выполнилось, и
# установщик ушёл в ветку «init.d не найден — запускаю руками». Клиент и панель
# работали, пока не перезагрузили роутер.
is_openwrt_procd() {
	[ -d /etc/init.d ] || return 1
	[ -f /etc/rc.common ] || [ -x /sbin/procd ] || [ -x /usr/sbin/procd ] || return 1
	return 0
}

# autostart_ok — автозапуск РЕАЛЬНО настроен? Проверяется факт, а не намерение:
# файл на месте, исполняемый, а для procd — ещё и симлинк в /etc/rc.d (его
# создаёт `enable`; без него служба не поднимется после перезагрузки).
autostart_ok() {
	INIT="$1"
	[ -f "$INIT" ] && [ -x "$INIT" ] || return 1
	case "$INIT" in
		/etc/init.d/*)
			ls /etc/rc.d/*"$(basename "$INIT")" >/dev/null 2>&1 || return 1
			;;
	esac
	return 0
}

# stage_init_script — принести init-скрипт ДО того, как что-либо записано.
#
# Это и есть лекарство от половинного состояния: если init-скрипта нет, отказ
# случится здесь, когда ни конфига, ни DEVICE_ID ещё не существует. Раньше он
# качался в setup_initd, то есть уже после setup_config, и роутер оставался с
# конфигом без программы.
INIT_STAGED=""
INIT_TARGET=""
stage_init_script() {
	mkdir -p "$RUN_DIR" 2>/dev/null || true
	if [ -d "$INITD_ENTWARE_DIR" ]; then
		INIT_TARGET="$INITD_ENTWARE_DIR/S99qwdtt"
		INIT_SRCNAME="qwdtt-init-entware.sh"
	elif is_openwrt_procd; then
		INIT_TARGET="/etc/init.d/qwdtt"
		INIT_SRCNAME="qwdtt-init-openwrt.sh"
	else
		say "ВНИМАНИЕ: ни $INITD_ENTWARE_DIR (Entware), ни procd не найдены — автозапуска не будет"
		INIT_TARGET=""
		return 0
	fi
	INIT_STAGED="$RUN_DIR/$INIT_SRCNAME"
	say "Беру init-скрипт заранее: $INIT_SRCNAME (до записи конфига)"
	fetch_to_target "$INIT_SRCNAME" "$INIT_STAGED" 500 script ||
		die "Не скачать $INIT_SRCNAME. Без него автозапуск не настроить, а ставить наполовину нельзя"
}

setup_initd() {
	if [ -n "$INIT_TARGET" ] && [ -n "$INIT_STAGED" ] && [ -s "$INIT_STAGED" ]; then
		INITD="$INIT_TARGET"
		note_created "$INITD"
		if [ -f "$INITD" ] && grep -q '^# MERIDIAN-KMOD-BEGIN' "$INITD" 2>/dev/null && ! grep -q '^# MERIDIAN-KMOD-BEGIN' "$INIT_STAGED" 2>/dev/null; then
			{
				head -n 1 "$INIT_STAGED"
				awk '/^# MERIDIAN-KMOD-BEGIN/{p=1} p{print} /^# MERIDIAN-KMOD-END/{p=0; exit}' "$INITD"
				tail -n +2 "$INIT_STAGED"
			} > "$INITD.incoming" || die "Не собрать init-скрипт с блоком режима ядра v3"
		else
			cp "$INIT_STAGED" "$INITD.incoming" || die "Не положить init-скрипт в $(dirname "$INITD")"
		fi
		mv -f "$INITD.incoming" "$INITD" || die "Не подменить $INITD"
		chmod +x "$INITD"
		case "$INITD" in
			*/S99qwdtt)
				if [ "${PLATFORM:-}" = "entware" ] && [ -f /opt/var/lib/meridian-kmod/v3-installed ] && command -v sha256sum >/dev/null 2>&1; then
					_v3_isha=$(sha256sum "$INITD" 2>/dev/null | awk '{print $1}')
					case "$_v3_isha" in ''|*[!0-9a-f]*) _v3_isha="" ;; esac
					if [ "${#_v3_isha}" -eq 64 ] && [ "$(wc -l < /opt/var/lib/meridian-kmod/v3-installed 2>/dev/null | tr -d ' ')" -ge 5 ]; then
						awk -v s="$_v3_isha" 'NR==5{print s; next} {print}' /opt/var/lib/meridian-kmod/v3-installed > /opt/var/lib/meridian-kmod/v3-installed.new 2>/dev/null && \
							mv -f /opt/var/lib/meridian-kmod/v3-installed.new /opt/var/lib/meridian-kmod/v3-installed 2>/dev/null || rm -f /opt/var/lib/meridian-kmod/v3-installed.new 2>/dev/null
					fi
				fi
				;;
		esac
		case "$INITD" in
			/etc/init.d/*) "$INITD" enable 2>/dev/null || true; "$INITD" start 2>/dev/null || true
			               say "Автозапуск клиента (OpenWRT): включён" ;;
			*)             say "Автозапуск клиента (Entware): включён"; "$INITD" start || true ;;
		esac
		return 0
	fi
	# Сюда попадаем, только если init.d на роутере нет ВООБЩЕ (ни Entware, ни
	# procd). Тогда автозапуска не будет — и это говорится вслух, а не молча.
	say "init.d не найден — автозапуска нет, запускаю клиента вручную на этот сеанс"
	"$BIN_PATH" -peer "$PEER" -password "$PASSWORD" -vk "$VK_HASHES" -vk-anon-path "$ANON_PATH" -n "$N" -device-id "$DEVICE_ID" -listen 127.0.0.1:9000 < /dev/null > "$LOG_FILE" 2>&1 &
}

# write_web_init <куда> <имя в раздаче> — скачать init-скрипт панели.
#
# Без автозапуска панель живёт до первой перезагрузки, поэтому неудача здесь —
# это предупреждение, а не тихий пропуск: человек должен знать, что после
# перезагрузки панели не будет.
write_web_init() {
	note_created "$1"
	if fetch_to_target "$2" "$1" 300 script; then
		return 0
	fi
	say "ВНИМАНИЕ: не удалось скачать $2 — автозапуск панели НЕ настроен"
	return 1
}



# install_helper — хелпер управления на Keenetic/Entware под именем meridian-ctl (5.72, 18.10.2026; прежнее имя qwdtt-ctl) и
# ссылка qwdtt-ctl -> meridian-ctl для всего, что зовёт старое имя (cron, сторож, хуки NDM, панель, чужие инструкции).
# Настоящий файл один — meridian-ctl. Источник раздачи meridian-ctl; у зеркала, где его ещё нет, берём qwdtt-ctl (тот же файл).
# Не скачался ни тот, ни другой — прежний хелпер (если был) остаётся как был, установка не падает.
install_helper() {
	HELP="$INSTALL_DIR/meridian-ctl"
	note_created "$HELP"
	# Через тот же путь, что и бинари: не поверх боевого файла, с проверкой
	# шебанга и размера. Иначе оборванное скачивание оставляет вместо хелпера
	# огрызок, а хелпером человек чинит всё остальное.
	# mv -f поверх прежней ссылки meridian-ctl -> qwdtt-ctl (раскладка 5.71) заменяет саму ссылку, а не файл за ней.
	if fetch_to_target "meridian-ctl" "$HELP" 500 script || {
		say "  meridian-ctl в раздаче не нашёлся — беру тот же файл под прежним именем"
		fetch_to_target "qwdtt-ctl" "$HELP" 500 script
	}; then
		ctl_ssylka "$INSTALL_DIR"
		say "Хелпер управления установлен: meridian-ctl (набери 'meridian-ctl' для справки)"
		return
	fi
	# Ни одно имя не скачалось: пользуемся прежним, если оно есть (дальше по установке HELP зовут по пути).
	if [ -f "$INSTALL_DIR/qwdtt-ctl" ]; then HELP="$INSTALL_DIR/qwdtt-ctl"; else HELP="$INSTALL_DIR/meridian-ctl"; fi
	say "Хелпер meridian-ctl не скачался (не критично)"
}

# ctl_ssylka [каталог] — qwdtt-ctl -> meridian-ctl (см. install_helper). НЕФАТАЛЬНО. Работает, только если meridian-ctl —
# НАСТОЯЩИЙ файл (не ссылка: иначе получился бы круг). СИМВОЛИЧЕСКАЯ ссылка, относительная; подмена — ln -s во временное
# имя и mv, окна «имени нет» нет. Нет ссылок — жёсткая, нет и её — копия (cp -p). Повтор ничего не меняет.
ctl_ssylka() {
	_c_dir="${1:-$INSTALL_DIR}"; _c_dst="$_c_dir/meridian-ctl"; _c_old="$_c_dir/qwdtt-ctl"
	[ -f "$_c_dst" ] && [ ! -L "$_c_dst" ] || return 0
	if [ -L "$_c_old" ] && [ "$(readlink "$_c_old" 2>/dev/null)" = "meridian-ctl" ]; then return 0; fi
	rm -f "$_c_old.new" 2>/dev/null
	if ln -s meridian-ctl "$_c_old.new" 2>/dev/null || ln "$_c_dst" "$_c_old.new" 2>/dev/null || cp -p "$_c_dst" "$_c_old.new" 2>/dev/null; then
		if mv -f "$_c_old.new" "$_c_old" 2>/dev/null; then
			say "  ссылка для прежних вызовов хелпера поставлена"
			return 0
		fi
	fi
	rm -f "$_c_old.new" 2>/dev/null
	say "  ссылка для прежних вызовов хелпера не поставилась — meridian-ctl работает и без неё"
	return 0
}


# ---------- движок маршрутизации ----------
#
# ROUTE_MIN — пол, ловящий ГРУБЫЙ обрыв скачивания, и только его. Числа рядом,
# чтобы следующий человек видел отношение: сегодняшний движок 1.7 весит 66 448 Б,
# самая маленькая версия, которую мы когда-либо выкладывали (v1test) — 36 324 Б.
# Порог 20 000 лежит ниже обеих с запасом.
#
# Что будет, если движок ЗАКОННО похудеет ниже порога: скачивание откажет со
# словами «обрывок», и это надо будет чинить правкой порога. Но ПРИГОВОР уже
# установленному файлу выносится по СУММЕ, а не по размеру, — значит исправный,
# но похудевший движок на роутере битым не объявят никогда.
ROUTE_MIN=20000

# install_engine — принести движок и записать эталон суммы, если он подтверждён.
#
# Эталон (.meridian-route.sha) пишется ТОЛЬКО после успешной сверки скачанного с
# SHA256SUMS раздачи. Никогда — от файла, который просто лежит: сверка вещи с
# копией самой себя не может покраснеть, и подмена ПАРЫ «файл + .sha» прошла бы
# незамеченной (правило владельца от 24.08.2026).
install_engine() {
	ENGINE="$INSTALL_DIR/meridian-route"
	# ЭТАЛОН — ОДИН ПУТЬ НА ВСЕХ, и он там, где эталон ЧИТАЮТ (init-скрипт).
	# Разбор 25.08.2026: здесь эталон писался рядом с бинарём ($INSTALL_DIR), а
	# init читает его из /opt/etc/qwdtt/. Пишущий и читающий смотрели в разные
	# файлы, и «эталон переписан» не значило ничего.
	# Строка ниже обязана СОВПАДАТЬ со строкой в qwdtt-init-entware.sh и
	# qwdtt-ctl — это проверяет сканер в test-scripts.sh.
	ENGSHA="${QWDTT_ROUTE_SHA:-${QWDTT_CONF_DIR:-/opt/etc/qwdtt}/.meridian-route.sha}"
	# Прежнее место: снимаем, чтобы не осталось файла, который никто не читает.
	rm -f "${QWDTT_ROUTE_SHA_OLD:-/opt/bin/.meridian-route.sha}" 2>/dev/null || true
	note_created "$ENGINE"
	if ! fetch_to_target "meridian-route" "$ENGINE" "$ROUTE_MIN" script; then
		say "Движок маршрутизации не скачался — установка продолжается без него."
		say "  Клиент без движка работает; маршрутизации по списку адресов не будет."
		say "  Доустановить потом: meridian-ctl repair"
		rm -f "$ENGSHA" 2>/dev/null || true
		return 0
	fi
	if [ "$FETCH_VERIFIED" = 1 ] && command -v sha256sum >/dev/null 2>&1; then
		sha256sum "$ENGINE" | awk '{print $1}' > "$ENGSHA" 2>/dev/null
		note_created "$ENGSHA"
		say "Движок маршрутизации установлен, эталон суммы записан"
	else
		# Сумма не подтверждена манифестом — эталона быть НЕ ДОЛЖНО, иначе он
		# закрепит непроверенное и все дальнейшие сверки будут зелёными зря.
		rm -f "$ENGSHA" 2>/dev/null || true
		say "Движок маршрутизации установлен, но сумма манифестом НЕ подтверждена —"
		say "  эталон не записываю. Проверить позже: meridian-ctl repair"
	fi
	return 0
}

# install_ru_snimki — снимки «RU напрямую» (ru-ranges/ru-domains) рядом с движком.
#
# Движок с 1.94 грузит их только с суммой, зашитой в нём самом, и без них белый
# режим отказывает «нет файла». Имена и суммы берутся ИЗ ПОСТАВЛЕННОГО ДВИЖКА
# (одна копия факта, как в ustanovka-route.sh, раздел 1б); fetch_to_target ещё и
# сверяет с SHA256SUMS раздачи. Отказ установку не валит: чёрный режим без
# снимков работает, а автообновление докачает их позже.
install_ru_snimki() {
	[ -f "$ENGINE" ] || return 0
	_rud="${QWDTT_CONF_DIR:-/opt/etc/qwdtt}"
	for _k in RANGES DOMAINS ISKL; do
		_f=$(sed -n "s|^RU_${_k}_FILE=\"\\\$RUDIR/\(.*\)\"\$|\1|p" "$ENGINE" | head -1)
		_s=$(sed -n "s|^RU_${_k}_SHA=\"\([0-9a-f]*\)\"\$|\1|p" "$ENGINE" | head -1)
		# 5.73 (19.10.2026): движок 1.113+ принимает ДВЕ суммы списка — RU_DOMAINS_SHA (расширенный) и RU_DOMAINS_SHA_OLD (прежний,
		# тот, что в раздаче). Раньше сверялась только первая: файл из раздачи считался «чужим» и удалялся, и белый режим отказывал
		# «нет файла». Файл с любой из двух сумм — свой.
		_o=$(sed -n "s|^RU_${_k}_SHA_OLD=\"\([0-9a-f]*\)\"\$|\1|p" "$ENGINE" | head -1)
		[ -n "$_f" ] && [ -n "$_s" ] || continue
		_have=$(sha256sum "$_rud/$_f" 2>/dev/null | cut -d' ' -f1)
		if [ -f "$_rud/$_f" ] && { [ "$_have" = "$_s" ] || { [ -n "$_o" ] && [ "$_have" = "$_o" ]; }; }; then
			continue
		fi
		note_created "$_rud/$_f"
		_min=1000; [ "$_k" != ISKL ] || _min=500   # файл исключений короче снимков (741 Б)
		if ! fetch_to_target "$_f" "$_rud/$_f" "$_min" list; then
			if [ "$_k" = ISKL ]; then say "Файл исключений $_f не скачался — белый режим работает и без него; докачается при обновлении"; else say "Снимок $_f не скачался — белый режим заработает после автоматического ночного обновления или повторного запуска установщика"; fi
			continue
		fi
		_have=$(sha256sum "$_rud/$_f" 2>/dev/null | cut -d' ' -f1)
		if [ "$_have" != "$_s" ] && { [ -z "$_o" ] || [ "$_have" != "$_o" ]; }; then
			rm -f "$_rud/$_f" 2>/dev/null || true
			if [ "$_k" = ISKL ]; then say "Файл исключений $_f не сошёлся с суммой в движке — не оставляю (белый режим работает и без него)"; else say "Снимок $_f не сошёлся с суммой в движке — не оставляю"; fi
			continue
		fi
		chmod 644 "$_rud/$_f" 2>/dev/null || true
		if [ "$_k" = ISKL ]; then say "Файл исключений $_f на месте"; else say "Снимок $_f на месте"; fi
	done
	return 0
}

# install_dns_entware — докачать и запустить ustanovka-dns.sh как ПОСЛЕДНИЙ
# шаг основной установки на Entware. Владелец 15.09.2026: «почему он отдельный
# от основного установщика? вшей в основной».
#
# НЕ ПЕРЕПИСАНО ВНУТРЬ install.sh, А ВЫЗЫВАЕТСЯ — ustanovka-dns.sh остаётся
# ОДНИМ файлом на троих вызывающих (сам он же: переезд парка, /api/update
# панели), это сделано намеренно и объяснено в его собственной шапке: три
# копии одной логики разъезжались молча, и это стоило реальных аварий
# (правило 51). Переписывание его тела прямо сюда вернуло бы ровно ту
# опасность, а не убрало её. Здесь — просто автоматический вызов, чтобы для
# КЛИЕНТА это выглядело как один установщик, ставящий всё сразу.
#
# НЕФАТАЛЬНО. DNS — дополнительный компонент (свой список доменов), а не
# базовый: клиент и панель работают и без него. Отказ здесь не должен валить
# установку клиента/панели — та же логика, что у install_engine выше.
#
# ТОЛЬКО ENTWARE. На OpenWrt meridian-dns уже ставится раньше, отдельной
# веткой (install_openwrt_part, см. выше) — второй раз его звать здесь
# означало бы два разных пути установки одного и того же компонента.
#
# QWDTT_SKIP_DNS=1 — ТОЛЬКО для прогонов: ustanovka-dns.sh тянет ipset и
# реальные системные пакеты (opkg install), гонять это в каждом стенде было
# бы медленно и не про то, что стенд проверяет.
# dochernij — запуск дочернего скрипта (DNS, анти-DPI). Кратко: его вывод — в журнал, на экран строка итога, при сбое
# последние строки журнала (диагностика). QWDTT_VERBOSE=1 — прямой вывод, как раньше.
dochernij() {
	if [ "${QWDTT_VERBOSE:-0}" = 1 ]; then sh "$1"; return $?; fi
	_dc_n=$(wc -l < "$QWDTT_INSTALL_LOG" 2>/dev/null || echo 0)
	_dc_t="$1.vyvod"
	sh "$1" > "$_dc_t" 2>&1 && _dc_rc=0 || _dc_rc=$?
	vid_potok < "$_dc_t" >> "$QWDTT_INSTALL_LOG" 2>/dev/null; rm -f "$_dc_t"
	[ "$_dc_rc" = 0 ] && { echo "[meridian]   Этап завершён. Установка продолжается…"; return 0; }
	echo "[meridian]   не встал (код $_dc_rc), последние строки:"
	tail -n +"$((_dc_n + 1))" "$QWDTT_INSTALL_LOG" 2>/dev/null | tail -n 12 | sed 's/^/    /'
	return "$_dc_rc"
}

install_dns_entware() {
	[ "$PLATFORM" = "openwrt" ] && return 0
	[ "${QWDTT_SKIP_DNS:-0}" = "1" ] && { say "сервер DNS: пропущен (QWDTT_SKIP_DNS=1)"; return 0; }
	DNS_INSTALLER="$RUN_DIR/.ustanovka-dns.sh"
	say ""
	etap "Ставлю сервер DNS"
	if ! fetch_to_target "ustanovka-dns.sh" "$DNS_INSTALLER" 5000 script; then
		say "Сервер DNS не скачался — установка клиента и панели прошла успешно,"
		say "  список доменов пока недоступен. Доустановить: sh $DNS_INSTALLER"
		say "  (или заново: wget -O /tmp/ustanovka-dns.sh ${BASE_URLS%% *}/ustanovka-dns.sh && sh /tmp/ustanovka-dns.sh)"
		return 0
	fi
	# КОД ВОЗВРАТА ustanovka-dns.sh — ЕГО ДОГОВОР (см. его же шапку): 0 —
	# встало и пережило перезапуск, 1 — отказ с полным откатом, 2 — не узнали.
	# Ни один из трёх не должен уронить install.sh целиком: DNS необязателен.
	if dochernij "$DNS_INSTALLER"; then
		say "Сервер DNS установлен."
	else
		say "Сервер DNS не встал (причина — в выводе выше). Установка клиента и"
		say "  панели при этом прошла успешно. Доустановить позже: sh $DNS_INSTALLER"
	fi
	return 0
}

# install_antidpi_entware — анти-DPI Кота 1 (движок, ctl с группами, свой
# автозапуск, независимое правило NFQUEUE 500) ПОСЛЕДНИМ шагом, после DNS:
# правило опирается на метку туннеля движка маршрутизации.
#
# ВЫЗЫВАЕТСЯ, а не переписано внутрь — ustanovka-antidpi.sh один на двоих
# (автообновление через KOMPONENTY и этот установщик), причины те
# же, что у install_dns_entware выше. Исполнитель сам проверяет память (≥20 МБ),
# модули ядра NFQUEUE, место; если стоит nfqws2 — останавливает и отводит его
# (не удаляет); при любой неудаче возвращает всё как было.
#
# НЕФАТАЛЬНО: анти-DPI — дополнение, клиент и панель работают без него.
# ТОЛЬКО ENTWARE: на OpenWrt анти-DPI ставит ustanovit_antidpi_openwrt.
# QWDTT_SKIP_ANTIDPI=1 — только для прогонов.
# Домены облака Keenetic/netcraze (KeenDNS, удалённый доступ) — в список «напрямую», мимо туннеля. 07.10.2026.
# Отдельный исполнитель, его же зовёт автообновление (KOMPONENTY). Не встал — установка не падает.
install_napryamuyu() {
	[ "${QWDTT_SKIP_NAPRYAMUYU:-0}" = "1" ] && return 0
	NAPR_INSTALLER="$RUN_DIR/.ustanovka-napryamuyu.sh"
	if ! fetch_to_target "ustanovka-napryamuyu.sh" "$NAPR_INSTALLER" 1000 script; then
		say "домены Keenetic напрямую: исполнитель не скачался — добавятся при автоматическом обновлении или повторном запуске установщика"
		return 0
	fi
	dochernij "$NAPR_INSTALLER" || say "домены Keenetic напрямую: не добавились (причина — в журнале установки)"
	return 0
}

# install_dns_out — DNS списка через туннель в чёрном режиме (слой `out` движка). Отдельный исполнитель ustanovka-out.sh:
# включает слой, проверяет, что имя из списка резолвится, и подтверждает; не проверилось — снимает. Решение владельца 18.10.2026.
# НЕФАТАЛЬНО. Keenetic/Entware: `meridian-route out …`; OpenWrt/nft (с 5.69): `meridian-mode out …` — платформу определяет сам исполнитель.
# QWDTT_SKIP_OUT=1 — для прогонов.
install_dns_out() {
	[ "${QWDTT_SKIP_OUT:-0}" = "1" ] && return 0
	OUT_INSTALLER="$RUN_DIR/.ustanovka-out.sh"
	if ! fetch_to_target "ustanovka-out.sh" "$OUT_INSTALLER" 500 script; then
		say "DNS списка через туннель: исполнитель не скачался — включится при следующем обновлении скриптов"
		return 0
	fi
	dochernij "$OUT_INSTALLER" || true
	return 0
}

install_antidpi_entware() {
	[ "$PLATFORM" = "openwrt" ] && return 0
	[ "${QWDTT_SKIP_ANTIDPI:-0}" = "1" ] && { say "анти-DPI: пропущен (QWDTT_SKIP_ANTIDPI=1)"; return 0; }
	ADPI_INSTALLER="$RUN_DIR/.ustanovka-antidpi.sh"
	say ""
	etap "Ставлю анти-DPI"
	if ! fetch_to_target "ustanovka-antidpi.sh" "$ADPI_INSTALLER" 5000 script; then
		say "Анти-DPI не скачался — клиент и панель установлены, анти-DPI"
		say "  доустановится автоматически ночью или повторным запуском установщика."
		return 0
	fi
	if dochernij "$ADPI_INSTALLER"; then
		say "Анти-DPI установлен."
	else
		say "Анти-DPI не встал (причина — в выводе выше). Клиент и панель при этом"
		say "  установлены. Повтор: автоматическое ночное обновление или повторный запуск установщика."
	fi
	return 0
}

install_probe() {
	PROBE="$INSTALL_DIR/qwdtt-probe.sh"
	# Через тот же путь, что бинари и хелпер: сырой $DL писал ПОВЕРХ боевого
	# файла и не проверял ни шебанга, ни суммы — оборвалось скачивание, и на
	# роутере вместо пробника огрызок.
	note_created "$PROBE"
	if ! fetch_to_target "qwdtt-probe.sh" "$PROBE" 500 script; then
		say "Диагностический пробник не скачался (не критично)"
		return 0
	fi
	# Entware хранит расписание в /opt/etc/crontabs, OpenWRT — в /etc/crontabs.
	# Сам пробник по умолчанию пишет в /opt/etc/crontabs/root, здесь только
	# подсказываем ему правильный файл на OpenWRT-роутерах.
	if [ -d "$INITD_ENTWARE_DIR" ]; then
		PROBE_CRONFILE="/opt/etc/crontabs/root" "$PROBE" install >/dev/null 2>&1 || true
	else
		PROBE_CRONFILE="/etc/crontabs/root" "$PROBE" install >/dev/null 2>&1 || true
	fi
	say "Диагностика канала: $PROBE (раз в минуту, лог /opt/var/log/meridian-probe.log)"
}


WEB_INITD=""

# panel_port_listening — порт панели (8090) реально слушается? Без внешних
# зависимостей: /proc/net/tcp есть всегда, а wget/curl на роутере может не
# быть. Тот же приём, что в qwdtt-web-updater.sh (проверен там прогонами) —
# ОБА файла, tcp и tcp6, потому что панель на Go слушает двойным стеком, и
# сокет виден ТОЛЬКО в tcp6. Заведён здесь отдельно, а не общим вызовом: этот
# файл раздаётся и исполняется самостоятельно, без соседних скриптов рядом.
panel_port_listening() {
	for f in "${MERIDIAN_PROC_NET:-/proc/net}/tcp" "${MERIDIAN_PROC_NET:-/proc/net}/tcp6"; do
		[ -r "$f" ] || continue
		if awk -v p=":1F9A" '$2 ~ p"$" && $4 == "0A" {found=1} END{exit !found}' "$f" 2>/dev/null; then
			return 0
		fi
	done
	return 1
}

# say_panel_started — сказать про панель ПРАВДУ, а не факт запуска команды.
#
# До 14.09.2026 здесь стояло безусловное «Веб-панель установлена и запущена»
# сразу после вызова start — код возврата инициализационного скрипта не
# смотрели вовсе (у OpenWrt строка ещё и глушила stderr в /dev/null). Человек
# получал «запущена» даже когда панель не поднялась, и узнавал правду только
# когда открывал браузер (правило 52 — тихий код 0 это не «сделано»). Панель
# на слабом железе поднимается не мгновенно, поэтому — несколько попыток с
# паузой, а не один мгновенный опрос.
#
# ЗОВЁТСЯ ЧЕРЕЗ `|| true`, И ЭТО НЕ КОСМЕТИКА (найдено прогоном 15.09.2026).
# В файле стоит `set -e`: функция, вернувшая 1 простым оператором, роняет ВЕСЬ
# установщик на месте. То есть медленная панель (>10 с на слабом железе) не
# просто печатала бы предупреждение, а обрывала установку сразу после неё —
# без отчёта про автозапуски и без финальных строк. Предупреждение о том, что
# порт молчит, — это повод сказать человеку, а не повод бросить установку
# половинной. Прогон поймал это на 17 красных проверках, эталон (боевой
# install.sh без этой функции) их не давал.
say_panel_started() {
	i=0
	while [ "$i" -lt 10 ]; do
		if panel_port_listening; then
			say "Веб-панель установлена и запущена"
			PANEL_ZHIVA=1
			return 0
		fi
		i=$((i + 1))
		sleep 1
	done
	say "!!! панель установлена, но порт 8090 за 10 секунд не ответил — проверь: $WEB_INITD status"
	PANEL_ZHIVA=0
	return 1
}

install_web() {
	WEBBIN="$INSTALL_DIR/qwdtt-web"
	# 27.10.2026: если панель уже переложена на новое имя (meridian-ctl names migrate), заменяем настоящий файл, а не ссылку.
	[ -e "$INSTALL_DIR/meridian-web" ] && WEBBIN="$INSTALL_DIR/meridian-web"
	note_created "$WEBBIN"
	# ИМЯ ПАНЕЛИ — СВОЁ ДЛЯ КАЖДОЙ ПЛАТФОРМЫ. Сборка под нативный OpenWrt
	# отличается не только путями внутри: она знает про procd, про /etc/qwdtt и
	# про то, что здесь нет qwdtt-ctl. Парковая панель на OpenWrt поднимется и
	# будет показывать «остановлен» при живом туннеле — мы это уже видели.
	WEBFILE=$(dist_name "qwdtt-web-$ARCH")
	# Качаем НЕ поверх боевого файла. Прежняя строка писала прямо в $WEBBIN, и
	# оборванное скачивание оставляло роутер без панели — ровно это и случилось
	# 17.08.2026, только через другой путь.
	if ! fetch_to_target "$WEBFILE" "$WEBBIN" 1000000 elf panel-manifest-required; then
		say "Веб-панель не скачалась (не критично) — прежняя панель, если была, не тронута"
		return
	fi

	# Существующий пароль панели сохраняется при повторной установке.
	# На новом устройстве файл не создаётся и действует прежний умолчательный режим.

	# init-скрипты панели скачиваются из раздачи, а не пишутся здесь heredoc-ом.
	# Причина: пока они жили только внутри install.sh, у уже установленных
	# роутеров автозапуск не обновлялся ничем — правка доезжала переустановкой,
	# то есть никогда.
	# ВЕТВИМСЯ ПО PLATFORM, А НЕ ПО ВТОРОМУ СПОСОБУ ОПОЗНАНИЯ.
	#
	# Здесь стояло `if -d $INITD_ENTWARE_DIR … elif is_openwrt_procd`, то есть
	# платформа определялась ВТОРОЙ РАЗ и по другим признакам. Два независимых
	# определения одного и того же неизбежно расходятся (правило 51), и стенд
	# поймал это сразу: панель поставилась, а автозапуска у неё не появилось —
	# первая ветка не подошла, вторая не сработала, и ни одна не сказала ни слова.
	if [ "$PLATFORM" = "openwrt" ]; then
		WEB_INITD="$INITD_OPENWRT_DIR/qwdtt-web"
		write_web_init "$WEB_INITD" qwdtt-web-init-openwrt.sh
		chmod +x "$WEB_INITD"
		# Автозапуск — через общую функцию, которая проверяет ФАКТ (симлинк в
		# rc.d), а не код возврата enable: он у rc.common равен нулю и тогда,
		# когда ссылка не создалась.
		enable_openwrt_service qwdtt-web || OPENWRT_AUTOSTART_INCOMPLETE=1
		"$WEB_INITD" start 2>/dev/null
		say_panel_started || true
	elif [ -d "$INITD_ENTWARE_DIR" ]; then
		WEB_INITD="$INITD_ENTWARE_DIR/S98qwdtt-web"
		[ -e "$INITD_ENTWARE_DIR/S98meridian-web" ] && WEB_INITD="$INITD_ENTWARE_DIR/S98meridian-web"
		write_web_init "$WEB_INITD" qwdtt-web-init-entware.sh
		chmod +x "$WEB_INITD"
		"$WEB_INITD" start
		say_panel_started || true
	else
		# НИ ТА, НИ ДРУГАЯ — И ОБ ЭТОМ НАДО СКАЗАТЬ. Молчание здесь означало бы
		# «панель есть, автозапуска нет», и человек узнал бы об этом только после
		# перезагрузки, когда панель не открылась.
		say "!!! автозапуск панели не настроен: не найден ни $INITD_ENTWARE_DIR, ни procd"
	fi

	vecho ""
	vecho "=================================================================="
	vecho " ВЕБ-ПАНЕЛЬ:"
	# Без `grep -o`: этот ключ в BusyBox собирается отдельной опцией, а awk есть
	# везде и делает то же самое одним проходом (ревизия 18.08.2026 — после того,
	# как `od -A` оказался отсутствующим ключом, все такие места пересмотрены).
	LANIPS=$(ip -4 addr show 2>/dev/null | awk '$1=="inet"{split($2,a,"/"); ip=a[1];
		if (ip ~ /^192\.168\./ || ip ~ /^10\./ || ip ~ /^172\.(1[6-9]|2[0-9]|3[01])\./) print ip}')
	# приоритет: типовой домашний адрес роутера (обычно .1 в подсети /24), иначе первый найденный
	SHOWIP=$(printf '%s\n' "$LANIPS" | grep -E '^192\.168\.[0-9]+\.1$' | head -1)
	[ -z "$SHOWIP" ] && SHOWIP=$(printf '%s\n' "$LANIPS" | grep -E '\.1$' | head -1)
	[ -z "$SHOWIP" ] && SHOWIP=$(printf '%s\n' "$LANIPS" | head -1)
	[ -z "$SHOWIP" ] && SHOWIP="<IP роутера в локальной сети>"
	vecho "   http://$SHOWIP:8090"
	vecho "=================================================================="
}

# lan_adres — адрес роутера в домашней сети: br0 (Keenetic) или br-lan (OpenWrt). Пусто, если не узнать.
lan_adres() {
	for _li in br0 br-lan; do
		_la=$(ip -4 addr show dev "$_li" 2>/dev/null | awk '$1=="inet"{split($2,a,"/"); print a[1]; exit}' || true)
		[ -n "$_la" ] || _la=$(ifconfig "$_li" 2>/dev/null | sed -n 's/.*inet addr:\([0-9.]*\).*/\1/p; s/.*inet \([0-9.]*\).*/\1/p' | head -1 || true)
		case "$_la" in [0-9]*.[0-9]*.[0-9]*.[0-9]*) printf '%s\n' "$_la"; return 0 ;; esac
	done
	return 0
}
# panel_itog — последняя заметная строка установки: где панель, или почему её нет.
PANEL_ZHIVA=""
LUCI_STRANICA=0
panel_itog() {
	if [ ! -x "${WEBBIN:-$INSTALL_DIR/qwdtt-web}" ]; then
		etap "Панель управления не установлена. Чтобы поставить, запустите установку ещё раз той же командой; не поможет — пришлите журнал установки."
		return 0
	fi
	if [ "${PANEL_ZHIVA:-0}" != 1 ]; then
		etap "Панель управления установлена, но не ответила за 10 секунд. Перезагрузите роутер или запустите установку ещё раз; не поможет — пришлите журнал установки."
		return 0
	fi
	_pa=$(lan_adres); _pp=""
	[ -n "$_pa" ] || { _pa="192.168.1.1"; _pp=" (или адрес вашего роутера)"; }
	echo ""
	echo "=================================================================="
	etap "Панель управления: http://$_pa:8090$_pp"
	[ "${PLATFORM:-}" = openwrt ] && [ "${LUCI_STRANICA:-0}" = 1 ] && etap "  или в LuCI: Службы → Меридиан"
	echo "=================================================================="
	return 0
}

# MSS v4: only a clean Entware install, after its exact init is in place.
# Unsupported or incomplete installations are left to the original installer.
meridian_mss_clean_install() (
    [ "${PLATFORM:-}" = entware ] && [ "${MERIDIAN_MSS_CLEAN:-0}" = 1 ] || exit 0
    [ "${INIT_TARGET:-}" = /opt/etc/init.d/S99qwdtt ] || exit 1
    _mc_tmp=$(mktemp "${TMPDIR:-/tmp}/meridian-mss-clean.XXXXXXXX") || exit 1
    trap 'rm -f "$_mc_tmp"' EXIT
    trap 'exit 1' HUP INT TERM
    cat > "$_mc_tmp" <<'MERIDIAN_V4_BUNDLE_END'
#!/bin/sh
# Local candidate; Entware/Keenetic only. No network downloads.
set -eu
umask 077
if [ "${MSS_FIXTURE:-}" = 1 ]; then root=${MSS_ROOT:?}; else root=; fi
opt="$root/opt"; init="$opt/etc/init.d/S99qwdtt"; state="$opt/var/lib/meridian-mss-install"
if [ -e "$root/etc/openwrt_release" ] || [ ! -d "$opt/etc/ndm/netfilter.d" ] || [ ! -f "$init" ] || [ -L "$init" ]; then
 echo 'MSS: unsupported platform, not installed' >&2; exit 2
fi
if [ -e "$state" ] || [ -L "$state" ]; then
 [ -d "$state" ] && [ ! -L "$state" ] && [ -f "$state/original-init" ] && [ ! -L "$state/original-init" ] || { echo 'MSS: unknown installation state' >&2; exit 2; }
 source_init="$state/original-init"
else
 source_init="$init"
fi
actual=$(sha256sum "$source_init" | awk '{print $1}')
case "$actual" in
 58ece8e05e2ed74ea74abb52f5cd28a6744070a9425625231dd36ea9d9a0b070) variant=hero-variant;;
 5f7637693a851d7dac5a6fc80b07f40ca9bb05ebe2d9cbf52af7535071de0a7d) variant=clean-variant;;
 *) echo 'MSS: unsupported init version, not installed' >&2; exit 2;;
esac
tmp=$(mktemp -d "${TMPDIR:-/tmp}/meridian-mss-bundle.XXXXXXXX") || exit 1
trap 'rm -rf "$tmp"' EXIT
trap 'exit 1' HUP INT TERM
base64 -d > "$tmp/payload.tgz" <<'MSS_PAYLOAD_END'
H4sIAAAAAAAC/+y9e3tT55kvPP/an+KJ7IwtIsmWOSQRcfqaYBJf4bSx07QbqBG2AG1syZVkSAaY
K0Bz6E4mhDRpM22TNElnOntn9ltjLBD4wHXxCeyvMJ/kvY/PaS3Z0Kaz3/d6N0mIpLXWs57jfb5/
98xcpVzLXyo3quVaa+j54fx8pVGdhS/5+Waz0Lzwdz/An2H4s294mP4/nPz/8O49e+1n+r24e9/u
3X9nhv/uP+HPYrNVbsDr/+7/n3/6nhk6W60NNS/09plXynNzlVlz9m1z9OCRSVM+16o0zLlqo3IZ
LphG5exidW52v6k0GvVG08DGuVSBX1uNt02rbi6XWzMXZuvnC73Vc+akyfRfOTI5OX1o4idTb5wY
L+WvZcyoKZrT+03rQqXWa+BP5a3KjN534tixqdKPrg3VF1pDTeyQvw3zlUuVWisD75qp12aqc5Xe
c9Veenq7+73b/+7//On2ZyY4/9VatZWfKddmq7PlVuUHOv7bn//du3fv25s4/88Xi//n/P/nnv9X
jh09NArH8b+8eXBqahq/lfJ0viqtmaGfX55ttfjvApyqc9cy+82BiaPufvgit2NzdOO1DNCU4t5C
cbgwMjyyzwxuLm+ubi5trmy24f/trfdK5vH38m1p84GBy0tb72x24Mv61g1TfLyaLRn4YWPr5tYN
uP+drQ/N1vXNDVMcecFs/n7zttl8BPeubd2Cyx2zeQdauo+/bUCjD6Gt9+HvTsFsfot3Gfp5Hf5e
hjbbm2vw3zp+N5v34J3L+BJ4GBvb+gg6Dh/h1Zt34W94Gp9f31wyr9ZzBt/F7XyIvb4P1x/B09c3
H8IQH2FHsSPu15y2tUzXoGc57MwdbgSnAj51NttZHs8K/NeGvjz+vrFYa1XnKyVTX2yZ+jkzX5mv
N95+vGrg+i+3YPgr0Pv5crVm/uOdz7DLy9DMCo8JZsHASKDzW9ehE22zddPAq1fxRTi9MBZaGjN4
ZOr5fSPFHMzqHprVLMzYl3AZ78EJ3Ho3WARo8N2gpWAGuO/wyluwVMbOH4wPVkPGiXPpLVwJev7q
sVdfGd0LnYE27sC73tn6Jdz50MA92OwGNmKghSX4Heepg1dubd7F/uEawGihqQ3o1AY89eqxI+NH
Dk8cmZiCoXwOz0NfDb1/lVcBW74vU72Ke2oZfu/gb+u0baijMASYVlzqNs8kDAaHt7lW6J2GpZi+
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
MSS_PAYLOAD_END
got=$(sha256sum "$tmp/payload.tgz" | awk '{print $1}')
[ "$got" = '233b77fc64b473d6ab96bbfeec0dfb9cdcbe705803c15dc9a04cbb32b4b8151c' ] || { echo 'MSS: invalid embedded payload' >&2; exit 1; }
tar -xzf "$tmp/payload.tgz" -C "$tmp"
sh "$tmp/$variant/install.sh" install
MERIDIAN_V4_BUNDLE_END
    _mc_sha=$(sha256sum "$_mc_tmp" | awk '{print $1}') || exit 1
    [ "$_mc_sha" = "7cbfe8e41eb1247d79a941048cd78aac92d6e91cb73a8d7e4e206d9acd18b922" ] || exit 1
    sh "$_mc_tmp"
)

# --- MAIN ---
#
# Установку можно ПОДКЛЮЧИТЬ без запуска: `QWDTT_INSTALL_SOURCE_ONLY=1 . install.sh`
# отдаёт функции и не трогает роутер. Нужно для проверок (test-scripts.sh):
# определение архитектуры и безопасное скачивание — как раз то, что нельзя
# проверять установкой на живом роутере.
if [ -n "${QWDTT_INSTALL_SOURCE_ONLY:-}" ]; then
	return 0 2>/dev/null || exit 0
fi

INSTALL_RUNNING=1
# fd 4 — экран для строк хода загрузки: их печатает наблюдатель, у которого stdout/stderr заглушены.
exec 4>&1
# Seed cron defaults only when the file contains no active configuration/jobs.
# Existing user jobs and existing environment settings are never rewritten.
meridian_cron_seed() (
    _ce_file=$1
    _ce_shell=$2
    _ce_path=/opt/bin:/opt/sbin:/opt/usr/bin:/opt/usr/sbin:/usr/bin:/usr/sbin:/bin:/sbin
    # This function may run under a minimal installer/cron environment.
    # Set its own path without changing the environment of the caller.
    PATH=$_ce_path
    export PATH
    LC_ALL=C
    export LC_ALL
    [ -x "$_ce_shell" ] || return 1
    _ce_dir=$(dirname "$_ce_file") || return 1
    mkdir -p "$_ce_dir" || return 1
    [ ! -L "$_ce_file" ] || return 1
    if [ ! -e "$_ce_file" ]; then
        ( umask 077; set -C; : > "$_ce_file" ) 2>/dev/null || return 1
    fi
    [ -f "$_ce_file" ] && [ -r "$_ce_file" ] && [ -w "$_ce_file" ] || return 1
    # A previous invocation is recognised only if its exact marker and values
    # occur before every active line and no later override exists. Other valid
    # user settings may work, but are left unchanged and reported unverified.
    _ce_valid_seed() {
        awk -v shell="$_ce_shell" -v path="$_ce_path" '
        /^[[:space:]]*$/ { next }
        /^[[:space:]]*#/ {
            if ($0 == "# meridian-cron-env-v1") { if (jobs) bad=1; marker++ }
            next
        }
        /^[[:space:]]*SHELL[[:space:]]*=/ {
            shells++; if (jobs || $0 != "SHELL=" shell) bad=1; next
        }
        /^[[:space:]]*PATH[[:space:]]*=/ {
            paths++; if (jobs || $0 != "PATH=" path) bad=1; next
        }
        { jobs++; if (!marker || !shells || !paths) bad=1 }
        END { exit !(marker == 1 && shells == 1 && paths == 1 && !bad) }
        ' "$_ce_file"
    }
    # Also notify on an unchanged, verified seed: a prior invocation could
    # have been interrupted after writing the headers but before cron.update.
    if _ce_valid_seed; then
        [ ! -L "$_ce_dir/cron.update" ] || return 1
        printf 'root\n' >> "$_ce_dir/cron.update" || return 1
        return 0
    fi
    if grep -Eq '^[[:space:]]*[^#[:space:]]' "$_ce_file"; then return 2; fi
    # Append only; a simultaneous external writer is never overwritten.
    # Comments without a terminal newline need separation from SHELL=.
    if [ -s "$_ce_file" ]; then
        _ce_last=$(tail -c 1 "$_ce_file" | od -An -t u1 | tr -d '[:space:]') || return 1
        [ "$_ce_last" = 10 ] || printf '\n' >> "$_ce_file" || return 1
    fi
    printf '# meridian-cron-env-v1\nSHELL=%s\nPATH=%s\n' "$_ce_shell" "$_ce_path" >> "$_ce_file" || return 1
    [ ! -L "$_ce_dir/cron.update" ] || return 1
    printf 'root\n' >> "$_ce_dir/cron.update" || return 1
    # Detect an external append ahead of our headers instead of claiming success.
    _ce_valid_seed || return 2
    return 0
)

# Ignore comments: only a cron command can count as a watchdog task.
meridian_watchdog_present() {
    awk '
        /^[[:space:]]*(#|$)/ { next }
        NF >= 7 {
            i=6
            if ($i == "env" || $i == "/usr/bin/env" || $i == "/opt/bin/env") i++
            while (i <= NF && $i ~ /^[A-Za-z_][A-Za-z0-9_]*=/) i++
            if ($i == "exec") i++
            if ($i == "/opt/bin/sh" || $i == "/bin/sh" || $i == "sh") i++
            if ($i == "/opt/etc/init.d/S99qwdtt" && $(i+1) == "watchdog") found=1
        }
        END { exit !found }
    ' "$1" 2>/dev/null
}

trap na_vyhod_install EXIT
say "=== Установка meridian ==="
detect_arch
meridian_client_preflight
check_env
dnsup_zapomnit
etap "Установка Meridian: $PLATFORM, $ARCH"
etap "Ставлю клиент"
# Порядок не случайный: сначала приносим ВСЁ, без чего установка не имеет
# смысла (бинарь и init-скрипт), и только потом трогаем конфиг. Отказ на
# скачивании обязан случаться там, где на роутере ещё ничего не создано.
stage_init_script
klient_snimok_do
owrt_zapomnit
download_bin
setup_config
# Before the init, route and DNS scripts add their cron jobs. On an existing
# nonempty file leave all user jobs/settings intact and report uncertainty.
if [ "${PLATFORM:-}" = "entware" ]; then
    if meridian_cron_seed /opt/etc/crontabs/root /opt/bin/sh; then
        MERIDIAN_CRON_ENV_STATE=managed
    else
        MERIDIAN_CRON_ENV_STATE=unverified
        say "Расписание: SHELL/PATH не настроены автоматически — в существующем crontab есть задания или среда недоступна; проверьте /opt/etc/crontabs/root"
    fi
fi
# Snapshot this BEFORE setup_initd; existing devices are not migrated here.
MERIDIAN_MSS_CLEAN=0
if [ "${PLATFORM:-}" = entware ] && [ "${INIT_TARGET:-}" = /opt/etc/init.d/S99qwdtt ] && \
   [ ! -e "$INIT_TARGET" ] && [ ! -L "$INIT_TARGET" ] && \
   [ ! -e /opt/var/lib/meridian-mss-install ] && [ ! -L /opt/var/lib/meridian-mss-install ]; then
    MERIDIAN_MSS_CLEAN=1
fi
setup_initd
if ! meridian_mss_clean_install; then
    say "ВНИМАНИЕ: MSS не установлен; проверьте настройки и журнал установки"
fi
install_openwrt_stack
if [ "$PLATFORM" = "openwrt" ]; then
	# qwdtt-ctl СЮДА НЕ СТАВИТСЯ. Он написан под Entware: зовёт /opt/bin,
	# читает /opt/var/log, управляет S99-автозапуском. На procd-прошивке он
	# не работает ни одной командой, но его НАЛИЧИЕ обманывает: панель искала
	# его как признак живого клиента и показывала «остановлен» при работающем
	# туннеле (замер на роутере владельца 12.09.2026). Лучше не ставить вовсе,
	# чем поставить нерабочим.
	if [ -x "$INSTALL_DIR/meridian-ctl" ]; then say "meridian-ctl поставлен: status, log, hashes, dion, key, key-check, dns-confdir, transport, repair"; else say "meridian-ctl не поставлен (его нет в раздаче) — клиент работает и без него"; fi
else
	install_helper
	# 12.10.2026: имя meridian-ctl нужно сообщениям установщика уже сейчас, а не в конце (идемпотентно)
	dublikaty_imen
fi
if [ "$PLATFORM" = "openwrt" ]; then
	# ПРОБНИК ЗДЕСЬ НЕ СТАВИТСЯ. Он ходит через qwdtt-ctl и пишет в
	# /opt/var/log; ни того, ни другого на этой платформе нет. Поставить его
	# «как есть» значит положить файл, который каждую минуту падает в cron и
	# растит журнал — тихо и без единой ошибки на экране.
	say "пробник канала: на этой прошивке не ставится (его работу делает сторож)"
fi
# 16.10.2026 (5.58, владелец: «пробник ведь уже не нужен»): при чистой установке пробник НЕ ставится — туннель
# проверяет и поднимает сторож (S99 watchdog, cron раз в 5 мин). Пробник видел только интерфейс «meridian» и на
# opkgtun0 писал ложный FAIL каждую минуту. Его однократная работа на новом роутере (строка RELAY_PEER) теперь
# делается сразу в setup_config. На прежних роутерах пробник остаётся: доводит переезд и RELAY_PEER.
# 21.10.2026 (клиент 21.10: удалил nfqws2 командой opkg remove --autoremove, и вместе с ним ушёл iptables, поставленный как его зависимость):
# движку маршрутов на Keenetic нужны iptables и ipset. Если их нет ни в Entware, ни в прошивке — докачиваем и говорим об этом.
# Не фатально: отказ opkg установку не валит, но человек узнаёт, что и как поставить руками.
proverit_iptables_entware() {
	[ "${PLATFORM:-}" = "openwrt" ] && return 0
	command -v opkg >/dev/null 2>&1 || return 0
	_pi_obnovlen=0
	for _pi_t in iptables ipset; do
		if [ -x "/opt/sbin/$_pi_t" ] || [ -x "/sbin/$_pi_t" ] || [ -x "/usr/sbin/$_pi_t" ] || command -v "$_pi_t" >/dev/null 2>&1; then
			continue
		fi
		if [ -n "${QWDTT_OFFLINE_DIR:-}" ]; then
			etap "Не найден $_pi_t — пробую поставить из локальных .ipk офлайн-комплекта…"
			for _pi_f in "$QWDTT_OFFLINE_DIR"/libmnl_*.ipk "$QWDTT_OFFLINE_DIR"/libipset_*.ipk "$QWDTT_OFFLINE_DIR"/"$_pi_t"_*.ipk; do
				[ -f "$_pi_f" ] && opkg install "$_pi_f" >/dev/null 2>&1 || true
			done
		else
			etap "Не найден $_pi_t (нужен для маршрутизации) — докачиваю через opkg…"
			if ! opkg install "$_pi_t" >/dev/null 2>&1; then
				if [ "$_pi_obnovlen" = 0 ]; then opkg update >/dev/null 2>&1 || true; _pi_obnovlen=1; fi
				opkg install "$_pi_t" >/dev/null 2>&1 || true
			fi
		fi
		if [ -x "/opt/sbin/$_pi_t" ] || [ -x "/sbin/$_pi_t" ] || [ -x "/usr/sbin/$_pi_t" ] || command -v "$_pi_t" >/dev/null 2>&1; then
			etap "$_pi_t установлен"
		else
			etap "!!! $_pi_t не поставился: без него маршрутизация не заработает. Выполните: opkg update && opkg install $_pi_t, затем meridian-ctl restart"
		fi
	done
	return 0
}
# Движок — ПОСЛЕ клиента и до панели. Отказ движка установку не валит: клиент без
# него работает, просто нет маршрутизации по списку адресов.
if [ "$PLATFORM" = "openwrt" ]; then
	# ПАРКОВЫЙ ДВИЖОК СЮДА НЕ СТАВИТСЯ. На этой платформе маршрут по метке
	# держит meridian-route-min (поставлен выше, в составе), а парковый
	# meridian-route рассчитан на ipset и Entware-пути. Два движка рядом — это
	# два хозяина у одного маршрута, и спорить они будут молча.
	say "движок маршрутизации: здесь работает meridian-route-min (поставлен выше)"
else
	proverit_iptables_entware
	etap "Ставлю движок маршрутизации"
	install_engine
	install_ru_snimki
fi
etap "Ставлю веб-панель"
install_web
owrt_perezapusk
owrt_dns_avtonastrojka
owrt_dhcp_bystro
owrt_luci_stranica
# Сервер DNS — ПОСЛЕДНИЙ шаг, после клиента, движка и панели. Владелец
# 15.09.2026: «почему он отдельный от основного установщика? вшей в основной».
install_dns_entware
# 13.10.2026: два клиента на чистой установке остались без DNS и узнали об этом лишь по диагностике — шаг DNS
# необязателен и его провал тонул в журнале. Теперь итог виден на экране.
dns_itog() {
	[ "${PLATFORM:-}" = "openwrt" ] && return 0
	[ "${QWDTT_SKIP_DNS:-0}" = "1" ] && return 0
	_di=0
	while [ "$_di" -lt 8 ]; do
		[ -s "${QWDTT_DNS_LISTEN:-/opt/var/run/meridian-dns.listen}" ] && return 0
		_di=$((_di + 1)); sleep 1
	done
	echo "[meridian][ВНИМАНИЕ] Сервер DNS не работает: «Свои маршруты» по доменам не заработают, пока его не запустить."
	echo "[meridian]   доустановить: wget -O /tmp/ustanovka-dns.sh ${BASE_URLS%% *}/ustanovka-dns.sh && sh /tmp/ustanovka-dns.sh"
	echo "[meridian]   причина — в журналах: $QWDTT_INSTALL_LOG и /opt/var/log/meridian-dns.log"
	say "ИТОГ: сервер DNS не работает"
	return 0
}
dns_itog
# QWDTT_TEST_PADENIE=<код> — ТОЛЬКО для прогонов: упасть с этим кодом голой командой (как упала бы любая неучтённая).
[ -z "${QWDTT_TEST_PADENIE:-}" ] || (exit "$QWDTT_TEST_PADENIE")
hero_seed || say "ВНИМАНИЕ: список маршрутов требует проверки"
# 5.66: сервер DNS стартовал ДО заливки списка (без групп) — перезапускаем и проверяем цепочку заворота.
zavorot_dns_posle_zalivki
# 21.10.2026 (владелец: «установщик не пишет адрес панели, добавь»; клиент 21.10 копировал вывод до конца установки и думал, что она зависла):
# адрес панели и предупреждение о длительности — СРАЗУ после установки панели, а не только в самом конце (panel_itog). Хвост установки
# (анти-DPI, режимы по умолчанию, DNS через туннель) занимает 2-4 минуты и молчит.
panel_rano() {
	[ -x "${WEBBIN:-$INSTALL_DIR/qwdtt-web}" ] || return 0
	_pr=$(lan_adres); _prn=""
	[ -n "$_pr" ] || { _pr="192.168.1.1"; _prn=" (или адрес вашего роутера)"; }
	etap "Панель управления: http://$_pr:8090$_prn"
	etap "Установка ещё идёт: впереди анти-DPI, режимы и DNS, это 2-4 минуты. Не закрывайте окно — в конце адрес панели будет повторён"
	return 0
}
panel_rano
# Анти-DPI — после DNS: правило очереди опирается на метку туннеля движка.
install_antidpi_entware
install_napryamuyu
opkgtun_sozdat
chernyj_po_umolchaniyu
belyj_po_umolchaniyu
# 18.10.2026: DNS списка через туннель (слой out) в чёрном режиме — после режимов по умолчанию и сервера DNS.
install_dns_out
# 16.10.2026 (клиент 2: после чистой установки ни одно задание по расписанию не выполнялось — ни сторож, ни
# пробник, ни DNS; crond: «ignoring file 'root' (no such user)» — нет /opt/etc/passwd). Последний шаг после всех,
# кто пишет в расписание (init клиента, пробник, DNS): crond видит пользователя root, строка сторожа на месте,
# crond для /opt/etc/crontabs запущен и перечитал список. Каждое присваивание из $(...) защищено: set -e.
storozh_itog() {
	[ "${PLATFORM:-}" = "openwrt" ] && return 0
	_sc=/opt/etc/crontabs
	[ -d /opt/etc ] || return 0
	mkdir -p "$_sc" 2>/dev/null || true
	[ -f "$_sc/root" ] || : > "$_sc/root" 2>/dev/null || true
	if ! grep -q '^root:' /opt/etc/passwd 2>/dev/null; then
		_su=$(grep '^root:' /etc/passwd 2>/dev/null | head -n 1) || _su=""
		[ -n "$_su" ] || _su='root:x:0:0:root:/opt/root:/bin/sh'
		printf '%s\n' "$_su" >> /opt/etc/passwd 2>/dev/null || true
		chmod 644 /opt/etc/passwd 2>/dev/null || true
		say "Расписание: в /opt/etc/passwd не было root — без него crond не выполнял задания; добавлен"
	fi
	if ! meridian_watchdog_present "$_sc/root"; then
		echo "*/5 * * * * PATH=/opt/bin:/opt/sbin:/opt/usr/bin:/opt/usr/sbin:/usr/bin:/usr/sbin:/bin:/sbin /opt/bin/sh /opt/etc/init.d/S99qwdtt watchdog >/dev/null 2>&1" >> "$_sc/root" 2>/dev/null || true
		say "Расписание: строка сторожа дописана"
	fi
	echo root >> "$_sc/cron.update" 2>/dev/null || true
	_sp=""
	for _sn in 1 2 3 4 5; do
		_sp=$(storozh_crond_pid "$_sc") || _sp=""
		[ -n "$_sp" ] && break
		case "$_sn" in
			1) [ -x /opt/etc/init.d/S10cron ] && { /opt/etc/init.d/S10cron start >/dev/null 2>&1 || true; } ;;
			3) crond -c "$_sc" -b >/dev/null 2>&1 || true ;;
		esac
		sleep 1
	done
	if [ -n "$_sp" ] && meridian_watchdog_present "$_sc/root"; then
		if [ "${MERIDIAN_CRON_ENV_STATE:-unverified}" = "managed" ]; then
			say "Сторож: crond запущен, задание есть в расписании; выполнение ещё не проверено"
		else
			say "Сторож: crond запущен и задание найдено, но SHELL/PATH cron не подтверждены"
		fi
	elif [ -n "$_sp" ]; then
		say "ВНИМАНИЕ: crond запущен, но задание сторожа не найдено"
	else
		echo "[meridian][ВНИМАНИЕ] crond не запустился — сторож и диагностика по расписанию работать не будут."
		echo "[meridian]   запустить вручную: crond -c /opt/etc/crontabs -b"
		say "ИТОГ: crond не запущен"
	fi
	return 0
}
# crond, читающий каталог $1: с «-c $1» или без -c, если каталог по умолчанию совпадает (как cron_serving_pid в init).
storozh_crond_pid() {
	_cd_def=$(crond --help 2>&1 | sed -n 's/.*-c DIR[^/]*\(\/[^ ]*\).*/\1/p' | head -n 1) || _cd_def=""
	[ -n "$_cd_def" ] || _cd_def=/opt/etc/crontabs
	for _cd_p in /proc/[0-9]*; do
		_cd_cmd=$(tr '\0' ' ' < "$_cd_p/cmdline" 2>/dev/null) || continue
		case "$_cd_cmd" in *crond*) ;; *) continue ;; esac
		case "$_cd_cmd" in *"-c $1 "*|*"-c $1") echo "${_cd_p#/proc/}"; return 0 ;; esac
		case "$_cd_cmd" in *" -c "*) continue ;; esac
		[ "$1" = "$_cd_def" ] && { echo "${_cd_p#/proc/}"; return 0; }
	done
	return 1
}
storozh_itog
say ""

# ---------- Утверждение про автозапуск, а не намёк ----------
#
# До 17.08.2026 установщик заканчивался строкой «Готово» и подразумевал, что
# автозапуск настроен. На GL-MT3000 (OpenWrt 25.12.5) его не было ВООБЩЕ: клиент
# и панель работали только потому, что их запустил сам установщик, и первая же
# перезагрузка роутера оставила бы человека ни с чем. Теперь установщик
# ПРОВЕРЯЕТ факт и говорит его вслух — либо честно признаётся, что не настроил.
ASOK=1
if [ -n "${INITD:-}" ] && autostart_ok "$INITD"; then
	say "автозапуск клиента настроен"
else
	ASOK=0
	say "!!! АВТОЗАПУСК КЛИЕНТА НЕ НАСТРОЕН — после перезагрузки роутера туннель не поднимется"
	if [ -n "${INITD:-}" ]; then
		say "    проверь: meridian-ctl status"
	else
		say "    ни /opt/etc/init.d (Entware), ни /etc/init.d с procd не найдены"
	fi
fi
if [ -n "${WEB_INITD:-}" ] && autostart_ok "$WEB_INITD"; then
	say "автозапуск настроен: $WEB_INITD (панель)"
else
	ASOK=0
	say "!!! АВТОЗАПУСК ПАНЕЛИ НЕ НАСТРОЕН — после перезагрузки роутера панель не поднимется"
fi
if [ "$ASOK" = 1 ]; then
	say "перезагрузка роутера переживается: оба автозапуска на месте"
else
	say "НАПИШИ ОБ ЭТОМ В ПОДДЕРЖКУ: установка прошла, но автозапуск неполный"
fi

# Временная подпорка S00meridian-fastnat: сказать о ней, если она есть.
#
# Она выключает АППАРАТНУЮ РАЗГРУЗКУ, то есть роутер начинает гонять трафик
# программно — это плата за работу маршрутизации до движка 1.16. После 1.16 она
# не нужна. Молча оставленная, она выглядит как штатная часть установки, и
# человек будет годами платить за неё скоростью, не зная об этом.
#
# Установщик её НЕ СНИМАЕТ: снимает владелец сам. Удаление чужого файла без
# спроса — не наша работа, а сказать о нём — наша.
if [ -e /opt/etc/init.d/S00meridian-fastnat ]; then
	say "ВНИМАНИЕ: найдена временная подпорка /opt/etc/init.d/S00meridian-fastnat"
	say "    она выключает аппаратную разгрузку роутера (трафик идёт программно)"
	say "    после движка 1.16 она НЕ НУЖНА; снять её нужно вручную, установщик её не трогает"
fi

klient_perezapustit_posle_smeny_klyucha
klient_perezapusk_pri_izmenenii
dublikaty_imen
dnsup_zamer "перед итогом"
dnsup_pochinit
# подключение «Meridian» в прошивке создаётся в фоне и может изменить DNS позже — проверяем ещё раз через минуту и через три
( ( sleep 60; dnsup_zamer "через 60 с после установки"; dnsup_pochinit; sleep 120; dnsup_zamer "через 3 мин после установки"; dnsup_pochinit ) >/dev/null 2>&1 & ) 2>/dev/null
say "Управление: meridian-ctl {start|stop|restart|status|log}"
say "Логи: $LOG_FILE"

# ПОВТОР АДРЕСА ПАНЕЛИ — САМЫМ ПОСЛЕДНИМ (рамка в install_web уезжает за экран: дальше идут DNS и opkg).
# 17.10.2026, владелец: «после установки не пишется адрес веб-панели, добавь». Прежний повтор печатался echo
# под условием и брал первый частный адрес из всех интерфейсов (мог показать адрес модема или туннеля).
# Теперь panel_itog: строка через etap (видна и в коротком выводе m.sh), адрес — с br0/br-lan, порт — 8090
# (панель слушает его жёстко: addr ":8090" в main.go, тот же порт ждут оба init-скрипта панели).
panel_itog
zhurnal_na_flesh
etap "Журнал установки (пришлите его, если что-то не заработало): $QWDTT_INSTALL_LOG"

etap "Завершаю установку. Проверяю дополнительный компонент VK Teams…"
# The standard installation is now complete. Leave its files in place even if
# the independent one-slot operation fails or is interrupted.
INSTALL_ZAVERSHEN=1
CREATED_LIST=""
OWRT_UNDO=""
trap - INT TERM HUP
if teams_one_slot_gate >/dev/null 2>&1; then
    QWDTT_VERBOSE=1 say "Компонент VK Teams установлен. Подключение нужно проверить отдельно."
else
    say "Код завершения дополнительного этапа VK Teams — $?"
    if [ "${PLATFORM:-}" = entware ] && [ "${MERIDIAN_INSTALLED_CLIENT:-}" = 4.3.29.3 ]; then
        QWDTT_VERBOSE=1 say "На Entware для VK Teams нужен совместимый комплект панели и клиента. Установка DION проверяется отдельно."
    fi
    QWDTT_VERBOSE=1 say "Необязательный этап VK Teams не пройден, стандартная установка сохранена."
fi

install_kmod_entware() {
    [ "${PLATFORM:-}" = "entware" ] || return 0
    [ "${QWDTT_SKIP_KMOD:-0}" = "1" ] && return 0
    case "${ARCH:-}" in mipsle|arm64) ;; *) return 0 ;; esac
    etap "Ставлю режим ядра v3 (если поддерживается моделью)…"
    _kmod_base=""
    _kmod3_tmp="/tmp/meridian-kmod-v3.$$.sh"
    _kmod_sums_tmp="/tmp/meridian-kmod-sums.$$"
    _kmod_log="${QWDTT_INSTALL_LOG:-/dev/null}"
    for _kb in $BASE_URLS; do
        _kmod_dl_ok=0
        _kmod_sums_ok=0
        if command -v curl >/dev/null 2>&1; then
            curl -fsSL --connect-timeout 5 --max-time 30 -o "$_kmod3_tmp" "$_kb/kmod/ustanovka-kmod-v3.sh" 2>>"$_kmod_log" && _kmod_dl_ok=1
            [ "$_kmod_dl_ok" = 1 ] && curl -fsSL --connect-timeout 5 --max-time 15 -o "$_kmod_sums_tmp" "$_kb/kmod/SHA256SUMS" 2>>"$_kmod_log" && _kmod_sums_ok=1
        elif command -v timeout >/dev/null 2>&1; then
            timeout 30 wget -qO "$_kmod3_tmp" "$_kb/kmod/ustanovka-kmod-v3.sh" 2>>"$_kmod_log" && _kmod_dl_ok=1
            [ "$_kmod_dl_ok" = 1 ] && timeout 15 wget -qO "$_kmod_sums_tmp" "$_kb/kmod/SHA256SUMS" 2>>"$_kmod_log" && _kmod_sums_ok=1
        else
            wget -qO "$_kmod3_tmp" "$_kb/kmod/ustanovka-kmod-v3.sh" 2>>"$_kmod_log" && _kmod_dl_ok=1
            [ "$_kmod_dl_ok" = 1 ] && wget -qO "$_kmod_sums_tmp" "$_kb/kmod/SHA256SUMS" 2>>"$_kmod_log" && _kmod_sums_ok=1
        fi
        if [ "$_kmod_dl_ok" = 1 ] && [ -s "$_kmod3_tmp" ] && head -n 1 "$_kmod3_tmp" 2>/dev/null | grep -q '^#!'; then
            _kmod_sha_ok=0
            if [ "$_kmod_sums_ok" = 1 ] && [ -s "$_kmod_sums_tmp" ]; then
                _kmod_want=$(awk '$2 == "ustanovka-kmod-v3.sh" || $2 == "*ustanovka-kmod-v3.sh" || $2 == "./ustanovka-kmod-v3.sh" { print $1; exit }' "$_kmod_sums_tmp")
                _kmod_got=$(sha256sum "$_kmod3_tmp" 2>/dev/null | awk '{ print $1 }')
                case "$_kmod_want" in
                    *[!0-9a-f]*|'') ;;
                    *)
                        if [ "${#_kmod_want}" -eq 64 ] && [ "$_kmod_got" = "$_kmod_want" ]; then
                            _kmod_sha_ok=1
                        else
                            say "Режим ядра v3: контрольная сумма ustanovka-kmod-v3.sh с $_kb не совпала, пропускаю зеркало."
                        fi
                        ;;
                esac
            fi
            if [ "$_kmod_sha_ok" = 1 ]; then
                _kmod_base="$_kb/kmod"
                rm -f "$_kmod_sums_tmp"
                break
            fi
        fi
        rm -f "$_kmod3_tmp" "$_kmod_sums_tmp"
    done
    [ -n "$_kmod_base" ] || { say "Режим ядра v3: установщик недоступен или не прошёл проверку SHA256SUMS, остаётся штатный клиент."; return 0; }
    if sh "$_kmod3_tmp" "$_kmod_base" >>"$_kmod_log" 2>&1; then
        QWDTT_VERBOSE=1 say "Режим ядра (v3) активирован."
    else
        say "Режим ядра v3 для этой модели/ядра не активирован — остаётся штатный клиент."
    fi
    rm -f "$_kmod3_tmp"
    return 0
}
install_kmod_entware

QWDTT_VERBOSE=1 say "Готово. Установка Meridian завершена."
