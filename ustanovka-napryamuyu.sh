#!/bin/sh
# ustanovka-napryamuyu.sh — домены облака Keenetic/netcraze в список «напрямую» (07.10.2026, владелец: «выкатывай»;
# домены — Кот 1, на HERO стоят с 07.10). Удалённый доступ KeenDNS/netcraze.pro не должен идти через туннель.
# Зовётся кнопкой «Обновить веб-панель» (KOMPONENTY) и установщиком. Идемпотентно: что есть — не трогаем.
# Коды: 0 — всё на месте; 1 — не смог добавить ни одного; 2 — не узнали (нет сервера DNS).
[ "$#" -eq 0 ] || { echo "аргументов не принимаю"; exit 2; }
say() { echo "[napryamuyu] $1"; }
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
same_net16() {
	_addrs=$(local_ipv4) || return 1
	[ -n "$_addrs" ] || return 1
	echo "$_addrs" | awk -v gw="$1" '
		BEGIN { split(gw, g, ".") }
		{ split($1, o, "."); if (o[1] == g[1] && o[2] == g[2]) { found = 1 } }
		END { exit found ? 0 : 1 }'
}
_napr_default_bases=""
for _ip in 10.78.77.1 10.77.77.1; do
	if same_net16 "$_ip"; then
		_napr_default_bases="${_napr_default_bases:+$_napr_default_bases }http://$_ip:8080/bin"
	fi
done
_napr_default_bases="${_napr_default_bases:+$_napr_default_bases }http://45.10.247.23/bin https://raw.githubusercontent.com/JinComputers/meridian-router/entware http://138.124.78.252:8080/bin"
DOMENY="keenetic.ru keenetic.com keenetic.pro keenetic.link keenetic.name keenetic.io netcraze.ru netcraze.com netcraze.link netcraze.pro netcraze.club netcraze.io netcraze.name crazedns.ru omni.ru"
# run_limited <секунд> <команда...> — жёсткий предел для BusyBox wget без безопасного -T.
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
	wait "$_rl_p" 2>/dev/null
	_rl_rc=$?
	kill "$_rl_w" 2>/dev/null
	wait "$_rl_w" 2>/dev/null
	return "$_rl_rc"
}
fetch_to() { # $1 url, $2 файл
	rm -f "$2"
	if command -v curl >/dev/null 2>&1; then
		if curl -fsS -m 60 -o "$2" "$1" 2>/dev/null && [ -s "$2" ]; then return 0; fi
		rm -f "$2"
	fi
	# BusyBox: wget -T на части сборок падает (Segmentation fault) — ограничиваем через run_limited и чистим обрывки.
	if run_limited 60 wget -q -T 60 -O "$2" "$1" 2>/dev/null && [ -s "$2" ]; then return 0; fi
	rm -f "$2"
	if command -v timeout >/dev/null 2>&1; then
		if timeout 90 wget -q -O "$2" "$1" 2>/dev/null && [ -s "$2" ]; then return 0; fi
	else
		if run_limited 90 wget -q -O "$2" "$1" 2>/dev/null && [ -s "$2" ]; then return 0; fi
	fi
	rm -f "$2"
	return 1
}
# СНИМКИ «RU НАПРЯМУЮ» ДЛЯ ДВИЖКА KEENETIC (08.10.2026). Движок грузит ru-ranges/ru-domains только с суммой, зашитой
# в нём самом; клал их лишь ustanovka-route.sh, и только при смене версии движка — роутеры, где движок поставил
# install.sh, их не получили: «ОТКАЗ: нет файла /opt/etc/qwdtt/ru-ranges-2026.08.18.txt». Имена и суммы — из движка.
SNIMKI_NET=""
ENG=${NAPR_ENG:-/opt/bin/meridian-route}
if [ -f "$ENG" ]; then
	for _k in RANGES DOMAINS; do
		_f=$(sed -n "s|^RU_${_k}_FILE=\"\\\$RUDIR/\(.*\)\"\$|\1|p" "$ENG" | head -1)
		_s=$(sed -n "s|^RU_${_k}_SHA=\"\([0-9a-f]*\)\"\$|\1|p" "$ENG" | head -1)
		[ -n "$_f" ] && [ -n "$_s" ] || continue
		# 24.10.2026: движок 1.113+ принимает вторую (прежнюю) сумму снимка RU_*_SHA_OLD — раздача держит прежний снимок; принимаем обе.
		_o=$(sed -n "s|^RU_${_k}_SHA_OLD=\"\([0-9a-f]*\)\"\$|\1|p" "$ENG" | head -1)
		sha_ok() { [ "$1" = "$_s" ] || { [ -n "$_o" ] && [ "$1" = "$_o" ]; }; }
		_d=/opt/etc/qwdtt/$_f
		if [ -f "$_d" ] && sha_ok "$(sha256sum "$_d" | cut -d' ' -f1)"; then continue; fi
		_ok=0
		for _b in $_napr_default_bases; do
			fetch_to "$_b/$_f" "$_d.new" || continue
			if [ -s "$_d.new" ] && sha_ok "$(sha256sum "$_d.new" | cut -d' ' -f1)"; then mv -f "$_d.new" "$_d"; _ok=1; break; fi
			rm -f "$_d.new"
		done
		rm -f "$_d.new"
		[ "$_ok" = 1 ] && say "снимок $_f положен (сумма сошлась с движком)" || { say "ВНИМАНИЕ: снимок $_f не скачался — «RU напрямую» не включится"; SNIMKI_NET="$SNIMKI_NET $_f"; }
	done
fi

# ФИКСИРОВАННЫЕ ИМЕНА СПИСКОВ RU (24.10.2026, решение владельца: «новый список подключается автоматом при замене, не по сумме»).
# Движок 1.117+ читает $RUDIR/ru-whitelist.txt и $RUDIR/ru-iskljucheniya.txt по ИМЕНИ (проверка «здравого смысла» в самом движке), без
# зашитой суммы. Целостность СКАЧИВАНИЯ — по манифесту раздачи (SHA256SUMS): имя берём только если сумма файла сошлась со строкой манифеста.
# Заменили файл в раздаче (и строку манифеста) → при следующем «Обновить» роутер скачает и положит новый, затем `meridian-route ensure`.
# Старые движки (нет строки ru-whitelist.txt в теле) эту ветку не трогает. Любая неудача — не отказ установки: остаётся прежний путь.
FIXED_OK=0
if [ -f "$ENG" ] && grep -q 'ru-whitelist\.txt' "$ENG" 2>/dev/null; then
	_rd=${NAPR_RUDIR:-/opt/etc/qwdtt}
	_bases=${NAPR_BASES:-"$_napr_default_bases"}
	_chg=0; _bad=0
	for _n in ru-whitelist.txt ru-iskljucheniya.txt; do
		_got=""
		for _b in $_bases; do
			fetch_to "$_b/SHA256SUMS" "$_rd/.sums.$$" || continue
			_m=$(grep "  $_n\$" "$_rd/.sums.$$" | head -1 | cut -d' ' -f1)
			rm -f "$_rd/.sums.$$"
			[ -n "$_m" ] || continue
			if [ -f "$_rd/$_n" ] && [ "$(sha256sum "$_rd/$_n" | cut -d' ' -f1)" = "$_m" ]; then _got=same; break; fi
			fetch_to "$_b/$_n" "$_rd/$_n.new" || continue
			if [ "$(sha256sum "$_rd/$_n.new" | cut -d' ' -f1)" = "$_m" ]; then
				chmod 644 "$_rd/$_n.new" && mv -f "$_rd/$_n.new" "$_rd/$_n" && { _got=new; _chg=1; break; }
			fi
			rm -f "$_rd/$_n.new"
		done
		rm -f "$_rd/.sums.$$"
		case "$_got" in
			new)  say "список $_n обновлён (сумма сошлась с манифестом раздачи)" ;;
			same) say "список $_n уже актуален" ;;
			*)    _bad=1; say "список $_n по имени не скачался — остаётся прежний путь (по зашитой сумме)" ;;
		esac
	done
	[ "$_chg" = 1 ] && "$ENG" ensure < /dev/null > /dev/null 2>&1
	[ "$_bad" = 0 ] && { FIXED_OK=1; SNIMKI_NET=""; }
fi

if [ -x /opt/bin/meridian-dns ]; then
	BIN=/opt/bin/meridian-dns; CONF=${NAPR_CONF:-/opt/etc/qwdtt/meridian-dns-napryamuyu.yaml}; GR=direct
elif [ -x /usr/sbin/meridian-dns ]; then
	BIN=/usr/sbin/meridian-dns; CONF=${NAPR_CONF:-/etc/qwdtt/meridian-dns-napryamuyu.yaml}; GR="RU напрямую"
else
	[ -n "$SNIMKI_NET" ] && { say "ИТОГ: ОТКАЗ — не скачались снимки:$SNIMKI_NET"; exit 1; }
	say "сервера DNS нет — пропускаю"; exit 2
fi
if [ ! -f "$CONF" ]; then
	mkdir -p "$(dirname "$CONF")" && printf 'version: 0\ngroups: []\n' > "$CONF.new" && mv -f "$CONF.new" "$CONF" || { say "не создать $CONF"; exit 1; }
	say "создан $CONF"
fi
cp -p "$CONF" "$CONF.pered-napryamuyu" 2>/dev/null
est=0; dob=0; net=0
for d in $DOMENY; do
	if grep -q "rule: $d\$" "$CONF" 2>/dev/null; then est=$((est + 1)); continue; fi
	"$BIN" -config "$CONF" domains add "$d" --group "$GR" --create < /dev/null > /dev/null 2>&1
	case $? in 0|3) dob=$((dob + 1)) ;; *) net=$((net + 1)) ;; esac
done
say "домены Keenetic напрямую: уже было $est, добавлено $dob, не добавилось $net"
[ "$dob" -gt 0 ] || rm -f "$CONF.pered-napryamuyu"
if [ "$net" -gt 0 ] && [ "$dob" -eq 0 ] && [ "$est" -eq 0 ]; then
	[ -f "$CONF.pered-napryamuyu" ] && mv -f "$CONF.pered-napryamuyu" "$CONF"
	say "ИТОГ: ОТКАЗ — ни один домен не добавился"; exit 1
fi
if [ -n "$SNIMKI_NET" ]; then say "ИТОГ: ОТКАЗ — не скачались снимки:$SNIMKI_NET (белый режим не включится)"; exit 1; fi
say "ИТОГ: ЗЕЛЁНОЕ"; exit 0
