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
fi
# ============================================================
#  qwdtt installer  —  Keenetic (Entware) + OpenWRT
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
	*) echo "ОТКАЗ: QWDTT_CHANNEL='$QWDTT_CHANNEL' неизвестен. Можно: bin, beta" >&2; exit 1 ;;
esac
# ЭКСПОРТ — ОБЯЗАТЕЛЕН. 22.09.2026, живой случай (тестировщик 2): install.sh
# ЗНАЛ QWDTT_CHANNEL=beta, а ustanovka-dns.sh (вызывается ниже, ОТДЕЛЬНЫМ
# процессом через `sh "$DNS_INSTALLER"`) канал не получал вовсе — обычная
# shell-переменная не переживает границу процесса, только ЭКСПОРТИРОВАННАЯ.
# Шаг DNS беты молча ставил ПРОД (meridian-dns 0.16 вместо 0.35 из беты).
export QWDTT_CHANNEL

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
	for _ip in ${QWDTT_INTERNAL_BASES-10.77.77.1}; do
		if same_net16 "$_ip"; then
			# ТОТ ЖЕ $QWDTT_CHANNEL, что и у публичных источников выше — не
			# отдельная константа «/bin». Это и есть правка 22.09.2026.
			_urls="${_urls:+$_urls }http://$_ip:8080/$QWDTT_CHANNEL"
		fi
	done
	# GITHUB — ОСНОВНОЙ ПУБЛИЧНЫЙ ИСТОЧНИК, 15.09.2026: владелец, дословно,
	# «сделай основным зеркало на гитхабе». Ветка (entware/openwrt) уже
	# подставлена в PUBLIC_BASE_URL_GH ДО вызова этой функции — build_base_urls
	# вызывается ПОСЛЕ detect_platform именно ради этого (см. место вызова).
	# RU-ЗЕРКАЛО ПЕРВЫМ ИЗ ПУБЛИЧНЫХ — 17.10.2026, живой случай: Keenetic на 4G-модеме под белыми списками.
	# Маленькие файлы с Парижа проходят (проба VERSION_CLIENT его принимает), а клиент 4,2 МБ обрывается на
	# середине (журнал nginx: 2,4 МБ, потом 0,98 МБ); RU-зеркало под белыми списками работает (m.sh скачался
	# с него), но стояло последним и до него доходило только после 600-секундного предела. Клиенты у нас из РФ,
	# поэтому RU → GitHub → Париж. У беты RU пуст — порядок там GitHub → Париж, как был. Внутренний источник
	# шлюза (выше) остаётся первым. Сумму каждого файла по-прежнему сверяет SHA256SUMS, источник не важен.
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
			http://*|https://*) : ;;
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
		case " $_kc" in *" $BIN_PATH "*) return 0 ;; esac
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
owrt_tunnel() { ping -c 1 -W 3 10.77.77.1 >/dev/null 2>&1; }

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
		1fb1aea6faacd8f57180c7040cb804a5084f1bcb928b55809eabeada294d2f9b|2693828f087c2f16b9b80f83707d2c107d8a9bfdb87a1f9fb5780d5c6af75125|cdbf2e3bb573dccf71e1676c86114c2c0e29c70f59652b3b3037264d65f6c739|aca50771fdfba839470b3617e081000bbd09eeba37e391c10b8aebff560f131b|fcf4215e4043b8df1c13b53c8656596b8f748ca8c962695bdbcae63217deb030|4bdbd864f67bb71be1b9ba967b1b55a798db2b5a27ec58c50811f8b01c0cd0bc|f4270a9a3bbbfea7f67df28f8fb26d0f046f42c1f35bc18c5e20d2e7d64f3692|c8e5e0ceee70f4474915c4235786f6171ed416e674e6cb681465a9fefaad54da|2ed081b3aae79152dd70c84c78dd6d821423e186ccfb5158121902cc08d3494e|e87574c05caefe90c801dd5ab8c960628ebd6d54504ed47784e50c57a5840e4e|458dd4f39204530b42409af870481a886fed2334cb2fceeb5379058acad9df51|2b8e7e3806d5e7fd5655948fe48cf8506de4e20289e6d12fa2d37ad6a4be8186|8611f64626e25c0db39561d647ad33a23c9eca169db6a2c89040e5f3e606dc31|e2c590f049380257a02409c3ad849b7469ab56ae038b1a1010c3c9ac26aa1f0a|cc2e8d8af5e0f7be6349387469bb1322b09524339ef732e1c34987cad415da6c|c5dd237b0b6a3a28f3db18dcfb8687546a20671eb6f36ee45c119ed6bd4add10|21b977c9c3d6b6d2211275a2a14925fdd1bf03b4d0888510593968b968eddffa|2f4f7690feeee96bf20605622215b91fc5ff5ac90d2f192b100c899fe18b2313|5d348ed3754006250b61e379baf7980266b0b9565f07b466be72c03495b2789f|d0bc26dc8afd38af0c7cbe5883bf0f3457eb6a4ea49ba4bdc2648ac3221c2acd|d18310d59deb80f28822e3668a3ae398a9008077bfbe9a49576c108123f1ebd6|7145060bca21e09d6d931bb98c4b2131d07f4871dd955465bb5484c51842ebaa) return 0;;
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
	# Match the published 7.91 originals or our exact 7.92 candidate only.
	# Never replace third-party/custom local control or init scripts.
	for _ad_file in "$_a_ctl" "$_a_init"; do
		if [ -e "$_ad_file" ] || [ -L "$_ad_file" ]; then
			[ -f "$_ad_file" ] && [ ! -L "$_ad_file" ] || { say "  анти-DPI: нестандартный управляющий файл сохранён"; return 0; }
			_ad_sum=$(sha256sum "$_ad_file" 2>/dev/null | awk '{print $1}')
			case "$_ad_file:$_ad_sum" in
				"$_a_ctl:95748c42717ad88f5d32742ec2c6ed67647e2f0c55f1f6adf538bea2650c3e79"|"$_a_ctl:d0cb078b1924981fc974a43d2324552e322578d59a9afcadb51f2abd5fd5dd7a"|"$_a_ctl:debc6821cb2bb678c38fe95e4bb60f659ed30fd1e14e5afe983d969440cf0a21"|"$_a_ctl:c4c75d09025c82edc4f2a36be679d055211e0ebc94d8ab6cb7840e66327bfd8e"|"$_a_init:b6e565e90b2571d33d8076e2b1ec2f68bb10a6cd950b8cbb4158c11ebd86ebb5"|"$_a_init:575c4211ac5d64720d4720e31f1d106a5578df71ad70acb0143b1873ab92e76e") ;;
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
	_a_prior_init=0; _a_prior_enabled=0; _a_prior_running=0; _a_prior_marker=0
	[ -x "$_a_init" ] && { _a_prior_init=1; "$_a_init" enabled >/dev/null 2>&1 && _a_prior_enabled=1; }
	pidof meridian-antidpi >/dev/null 2>&1 && _a_prior_running=1
	[ -f "$_a_marker" ] && _a_prior_marker=1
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
	if [ "$_a_prior_init" = 1 ] && [ "$_a_prior_running" = 0 ] && [ "$_a_prior_marker" = 0 ] && ! owrt_antidpi_all_groups_off; then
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
		if [ -z "$_a_why" ] && owrt_antidpi_all_groups_off; then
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
	PASSWORD=$(printf '%s' "$PASSWORD" | tr -d ' \t\r\n' || true)
	case "$PASSWORD" in
		"") KLYUCH_POCHEMU="ключ не введён"; return 1 ;;
		*[!A-Za-z0-9_-]*)
			etap "Ключ не проверен: в нём есть знаки, которых в ключах Meridian не бывает. Продолжаю; панель проверит ключ после запуска."
			return 0 ;;
	esac
	_kq="$KLYUCH_URL?key=$PASSWORD"
	case "${DEVICE_ID:-}" in ""|*[!A-Za-z0-9-]*) ;; *) _kq="$_kq&device_id=$DEVICE_ID" ;; esac
	KLYUCH_OTVET=$(run_limited 20 $DL - "$_kq" 2>/dev/null | head -c 4000 | tr -d '\n\r' || true)
	_kq=""
	case "$KLYUCH_OTVET" in
		*'"status":"answered"'*) ;;
		*) KLYUCH_OTVET=""
		   etap "Ключ не проверен: сервер ключей не ответил. Продолжаю; панель проверит ключ после запуска."
		   return 0 ;;
	esac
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
		ping -c 1 -W 3 10.77.77.1 >/dev/null 2>&1 && return 0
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
	echo "[meridian] снято то, что успела создать эта попытка. Уже стоявшее не тронуто." >&2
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
	echo "[meridian] состояние роутера: вернул как было — половинной установки не осталось." >&2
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
fetch_to_target() {
	SRCNAME="$1"; DEST="$2"; MINSIZE="$3"; KIND="${4:-elf}"
	# FETCH_VERIFIED — БЫЛА ли сумма сверена с манифестом раздачи. Нужна тем, кто
	# после установки записывает эталон: эталон, записанный от файла, который
	# просто лёг, — это не эталон, а отпечаток, и сверка с ним не может покраснеть.
	FETCH_VERIFIED=0
	DDIR=$(dirname "$DEST")
	TMPF="$DDIR/.$(basename "$DEST").incoming"
	mkdir -p "$DDIR" 2>/dev/null || true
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
		say "Мало места в $DDIR: нужно ${NEEDKB} КБ, свободно ${AVAILKB} КБ — не хватает $((NEEDKB - AVAILKB)) КБ"
		say "Освободить: meridian-ctl cleanup"
		return 1
	fi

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
			if [ "$SZ" -ge "$MINSIZE" ]; then GOT=1; USEDBASE="$base"; break; fi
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
	if command -v sha256sum >/dev/null 2>&1; then
		SUMS="$DDIR/.SHA256SUMS.$$"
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
		qwdtt-*) echo "клиент" ;;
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
		http://10.77.77.1:*) echo "шлюз внутри туннеля" ;;
		*) _ii=${1#*://}; echo "${_ii%%/*}" ;;
	esac
}

# dl — загрузка выбранной формой. В файл — всегда со сторожем роста (run_limited_file, общий предел 600 с, DL_LIMIT):
# свой таймаут curl/wget ловит мёртвое соединение, но не всякое «замершее на середине». В поток (dl - …) — как было:
# формы с собственным таймаутом идут как есть, формы без него получают предел 600 с.
dl() {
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
	if command -v curl >/dev/null 2>&1; then
		try_form "curl -fsSL --connect-timeout 5 --max-time 600 -o" && return 0
	fi
	if command -v wget >/dev/null 2>&1; then
		# Порядок: сначала с таймаутом (он лучше — мёртвый источник не съест
		# минуту), но только если проба покажет, что эта сборка его умеет.
		try_form "wget -q -T 15 -O" && return 0  # bb-ok: ключ не предполагается, а ПРОБУЕТСЯ; не сработал — берём форму ниже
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
			try_form "wget -q -T 15 -O" && { say "Починилось: wget-ssl/ca-certificates поставлены через opkg."; return 0; }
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
	if grep -q "^$1=" "$CONF_FILE" 2>/dev/null; then
	# 26.10.2026: qwdtt.conf стал симлинком на meridian.conf. `mv` поверх симлинка
	# заменил бы сам симлинк обычным файлом (два разных файла). Идём до настоящего
	# файла и заменяем его; сам симлинк остаётся. Цепочка не длиннее 5 звеньев.
	_rt="$CONF_FILE"; _rn=0
	while [ -L "$_rt" ] && [ "$_rn" -lt 5 ]; do
		_rl=$(readlink "$_rt" 2>/dev/null); [ -n "$_rl" ] || break
		case "$_rl" in /*) _rt="$_rl" ;; *) _rt="${_rt%/*}/$_rl" ;; esac
		_rn=$((_rn + 1))
	done
		_scv_tmp="$_rt.tmp.$$"
		: > "$_scv_tmp" 2>/dev/null
		chmod 600 "$_scv_tmp" 2>/dev/null
		if sed "s|^$1=.*|$1=\"$2\"|" "$CONF_FILE" > "$_scv_tmp" 2>/dev/null && [ -s "$_scv_tmp" ]; then
			# `mv` заменяет ФАЙЛ, а не содержимое: права конфига становятся
			# правами временного. Без chmod конфиг с паролем туннеля уезжал в
			# 0644 — так это и случилось у владельца (05.09.2026). Ставим 0600
			# и на временный (до пароля в нём), и на конфиг после подмены.
			mv -f "$_scv_tmp" "$_rt" || { rm -f "$_scv_tmp"; return 1; }
			chmod 600 "$CONF_FILE" 2>/dev/null
		else
			rm -f "$_scv_tmp"; return 1
		fi
	else
		echo "$1=\"$2\"" >> "$CONF_FILE" || return 1
		chmod 600 "$CONF_FILE" 2>/dev/null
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
	_ncv=""
	for _ncvbase in $BASE_URLS; do
		_ncv=$(dl - "$_ncvbase/$(verfile_klienta)" 2>/dev/null | head -c 30 | tr -d '\n\r')
		[ -n "$_ncv" ] && break
	done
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
    _rv_url="${MERIDIAN_RELAY_LINKS_URL:-https://cdn.jincomputers.win/v1/relay-links?format=text}"
    case "$_rv_url" in https://*) ;; *) return 1;; esac
    _rv_out=""
    if command -v curl >/dev/null 2>&1; then
        _rv_out=$(run_limited 20 curl -fsS --connect-timeout 5 --max-time 20 -H 'Content-Type: application/json' --data "$_rv_body" "$_rv_url" 2>/dev/null) || _rv_out=""
    fi
    if [ -z "$_rv_out" ]; then
        _rv_out=$(run_limited 20 wget -qO- --header='Content-Type: application/json' --post-data="$_rv_body" "$_rv_url" 2>/dev/null) || return 1
    fi
    _rv_vk=$(printf '%s\n' "$_rv_out" | sed -n 's/^VK=//p')
    _rv_dion=$(printf '%s\n' "$_rv_out" | sed -n 's/^DION=//p')
    case "$_rv_vk,$_rv_dion" in *[!A-Za-z0-9_,-]*) return 1;; esac
    [ "$(printf '%s\n' "$_rv_out" | wc -l | tr -d ' ')" = 2 ] || return 1
    SV_VK="$_rv_vk"; SV_DION="$_rv_dion"
    return 0
}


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
	fi
	PASSWORD="$_kn_sp"; DEVICE_ID="$_kn_sd"
	return 0
}

setup_config() {
	if [ -f "$CONF_FILE" ] && [ -z "${RECONFIG:-}" ]; then
		say "Конфиг уже есть (перезаписать: RECONFIG=1 sh install.sh)"
		klyuch_pri_nalichnom_konfige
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
	PEER="${PEER:-${VSHITO_PEER:-62.76.231.231:56000}}"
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
	if [ -z "$PASSWORD" ]; then printf "Ключ (пароль туннеля): "; read PASSWORD || PASSWORD=""; fi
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
		read PASSWORD || PASSWORD=""
		_ist_pass="спрошен у человека"
	done
	# При переустановке сохраняем ручные ссылки; серверный пул — только новой установке.
	SV_VK=""; SV_DION="${DION:-}"
	if [ -f "$CONF_FILE" ]; then
		_rv_saved=$(sed -n 's/^VK_HASHES="\([^"]*\)"$/\1/p' "$CONF_FILE" | head -1)
		case "$_rv_saved" in *[!A-Za-z0-9_,-]*) _rv_saved="";; esac
		[ -n "$VK_HASHES" ] || VK_HASHES="$_rv_saved"
		_rv_saved=$(sed -n 's/^DION="\([^"]*\)"$/\1/p' "$CONF_FILE" | head -1)
		case "$_rv_saved" in *[!A-Za-z0-9_,:/?=\&-]*) _rv_saved="";; esac
		[ -n "$SV_DION" ] || SV_DION="$_rv_saved"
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
	CLIENT_VER=""
	for cvbase in $BASE_URLS; do
		CLIENT_VER=$(dl - "$cvbase/$(verfile_klienta)" 2>/dev/null | head -c 30 | tr -d '\n\r')
		[ -n "$CLIENT_VER" ] && break
	done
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
	cat > "$CONF_FILE" <<EOF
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
	# RELAY_PEER (5.58): адрес шлюза резервного пути. Раньше его дописывал пробник первым запуском (значение то же,
	# что у пробника: <шлюз>:56004); пробник на чистую установку больше не ставится — пишем сразу.
	chmod 600 "$CONF_FILE"
	say "Конфиг сохранён: $CONF_FILE"
	opkgtun_vybor
	# ОТКУДА взялось каждое значение. Пароль и хеши не печатаем — только источник.
	say "  адрес сервера: $PEER ($_ist_peer)"
	say "  пароль:        задан ($_ist_pass)"
	if [ -n "$VK_HASHES" ]; then
		say "  хеши VK:       $(echo "$VK_HASHES" | tr ',' '\n' | grep -c . ) шт. ($_ist_vk)"
	else
		etap "Ссылки VK не заданы: клиент работает прямым путём. Ссылки VK нужны для резервного пути, добавьте их в веб-панели (раздел «Транспорт»)."
	fi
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
		cp "$INIT_STAGED" "$INITD.incoming" || die "Не положить init-скрипт в $(dirname "$INITD")"
		mv -f "$INITD.incoming" "$INITD" || die "Не подменить $INITD"
		chmod +x "$INITD"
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
# снимков работает, а кнопка «Обновить веб-панель» докачает их позже.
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
			if [ "$_k" = ISKL ]; then say "Файл исключений $_f не скачался — белый режим работает и без него; докачается при обновлении"; else say "Снимок $_f не скачался — белый режим заработает после «Обновить веб-панель»"; fi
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
	[ "$_dc_rc" = 0 ] && { echo "[meridian]   готово"; return 0; }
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
# (кнопка «Обновить веб-панель» через KOMPONENTY и этот установщик), причины те
# же, что у install_dns_entware выше. Исполнитель сам проверяет память (≥20 МБ),
# модули ядра NFQUEUE, место; если стоит nfqws2 — останавливает и отводит его
# (не удаляет); при любой неудаче возвращает всё как было.
#
# НЕФАТАЛЬНО: анти-DPI — дополнение, клиент и панель работают без него.
# ТОЛЬКО ENTWARE: на OpenWrt анти-DPI ставит ustanovit_antidpi_openwrt.
# QWDTT_SKIP_ANTIDPI=1 — только для прогонов.
# Домены облака Keenetic/netcraze (KeenDNS, удалённый доступ) — в список «напрямую», мимо туннеля. 07.10.2026.
# Отдельный исполнитель, его же зовёт кнопка «Обновить веб-панель» (KOMPONENTY). Не встал — установка не падает.
install_napryamuyu() {
	[ "${QWDTT_SKIP_NAPRYAMUYU:-0}" = "1" ] && return 0
	NAPR_INSTALLER="$RUN_DIR/.ustanovka-napryamuyu.sh"
	if ! fetch_to_target "ustanovka-napryamuyu.sh" "$NAPR_INSTALLER" 1000 script; then
		say "домены Keenetic напрямую: исполнитель не скачался — добавятся кнопкой «Обновить веб-панель»"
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
		say "Анти-DPI не скачался — клиент и панель установлены, анти-DPI можно"
		say "  поставить позже кнопкой «Обновить веб-панель» в панели."
		return 0
	fi
	if dochernij "$ADPI_INSTALLER"; then
		say "Анти-DPI установлен."
	else
		say "Анти-DPI не встал (причина — в выводе выше). Клиент и панель при этом"
		say "  установлены. Повторить: кнопка «Обновить веб-панель» в панели."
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
	if ! fetch_to_target "$WEBFILE" "$WEBBIN" 1000000; then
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
setup_initd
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
		etap "Не найден $_pi_t (нужен для маршрутизации) — докачиваю через opkg…"
		if ! opkg install "$_pi_t" >/dev/null 2>&1; then
			if [ "$_pi_obnovlen" = 0 ]; then opkg update >/dev/null 2>&1 || true; _pi_obnovlen=1; fi
			opkg install "$_pi_t" >/dev/null 2>&1 || true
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
say "Готово. Управление: meridian-ctl {start|stop|restart|status|log}"
etap "Готово."
say "Логи: $LOG_FILE"

# ПОВТОР АДРЕСА ПАНЕЛИ — САМЫМ ПОСЛЕДНИМ (рамка в install_web уезжает за экран: дальше идут DNS и opkg).
# 17.10.2026, владелец: «после установки не пишется адрес веб-панели, добавь». Прежний повтор печатался echo
# под условием и брал первый частный адрес из всех интерфейсов (мог показать адрес модема или туннеля).
# Теперь panel_itog: строка через etap (видна и в коротком выводе m.sh), адрес — с br0/br-lan, порт — 8090
# (панель слушает его жёстко: addr ":8090" в main.go, тот же порт ждут оба init-скрипта панели).
panel_itog
zhurnal_na_flesh
etap "Журнал установки (пришлите его, если что-то не заработало): $QWDTT_INSTALL_LOG"

# The standard installation is now complete. Leave its files in place even if
# the independent one-slot operation fails or is interrupted.
INSTALL_ZAVERSHEN=1
CREATED_LIST=""
OWRT_UNDO=""
trap - INT TERM HUP
if teams_one_slot_gate; then
    say "VK Teams: операция комплекта завершена; подключение требуется подтвердить отдельно"
else
    say "VK Teams пока не подтверждён; стандартная установка сохранена"
fi
