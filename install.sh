#!/bin/sh
#
# install.sh — установка check-inet
# Запускать на роутере из директории /opt/check-inet/
#

set -e

OPT_DIR="/opt/check-inet"
INITD_SRC="$OPT_DIR/init.d"
INITD_LINK="/etc/init.d/check-inet"
SBIN="/usr/sbin/check-inet"

die()  { echo "ОШИБКА: $1" >&2; exit 1; }
info() { echo "==> $1"; }

[ "$(id -u)" -eq 0 ] || die "Запустите от root"

[ -f "$OPT_DIR/check-inet.sh" ]   || die "Файл не найден: $OPT_DIR/check-inet.sh"
[ -f "$OPT_DIR/check-inet.conf" ] || die "Файл не найден: $OPT_DIR/check-inet.conf"
[ -f "$INITD_SRC" ]               || die "Файл не найден: $INITD_SRC"

info "Устанавливаем права..."
chmod +x "$OPT_DIR/check-inet.sh"
chmod +x "$INITD_SRC"

info "Создаём симлинк $INITD_LINK -> $INITD_SRC"
ln -sf "$INITD_SRC" "$INITD_LINK"

info "Создаём симлинк $SBIN -> $OPT_DIR/check-inet.sh"
ln -sf "$OPT_DIR/check-inet.sh" "$SBIN"

if command -v opkg >/dev/null 2>&1; then
    if ! command -v nc >/dev/null 2>&1; then
        info "Устанавливаем netcat..."
        opkg update >/dev/null 2>&1 && opkg install netcat || \
            echo "  WARN: не удалось установить netcat, будет использован nslookup"
    else
        info "netcat уже установлен"
    fi
fi

info "Включаем автозапуск..."
"$INITD_LINK" enable

info "Запускаем сервис..."
"$INITD_LINK" start

echo ""
echo "Готово!"
echo "  Статус:   $INITD_LINK status"
echo "  Логи:     logread | grep check-inet"
echo "  Конфиг:   $OPT_DIR/check-inet.conf"
echo "  Удалить:  sh $OPT_DIR/uninstall.sh"
