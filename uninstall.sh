#!/bin/sh
#
# uninstall.sh — удаление check-inet
# Запускать на роутере: sh /opt/check-inet/uninstall.sh
#

set -e

OPT_DIR="/opt/check-inet"
INITD_LINK="/etc/init.d/check-inet"
SBIN="/usr/sbin/check-inet"
NFT_TABLE="check_inet"

die()  { echo "ОШИБКА: $1" >&2; exit 1; }
info() { echo "==> $1"; }

[ "$(id -u)" -eq 0 ] || die "Запустите от root"

# Останавливаем сервис
if [ -f "$INITD_LINK" ] || [ -L "$INITD_LINK" ]; then
    info "Останавливаем сервис..."
    "$INITD_LINK" stop 2>/dev/null || true
    sleep 2
    "$INITD_LINK" disable 2>/dev/null || true
    info "Удаляем симлинк $INITD_LINK"
    rm -f "$INITD_LINK"
fi

# Чистим nftables (на случай если trap в скрипте не сработал)
info "Чистим nftables..."
nft delete table inet "$NFT_TABLE" 2>/dev/null || true

# Симлинк
[ -L "$SBIN" ] && rm -f "$SBIN" && info "Удалён симлинк $SBIN"

# Директория
#info "Удаляем $OPT_DIR ..."
#rm -rf "$OPT_DIR"

echo ""
echo "Готово! check-inet удалён."
