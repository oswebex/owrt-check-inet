#!/bin/sh
#
# check-inet.sh — блокирует ICMP если нет доступа к CHECK_HOST:CHECK_PORT
#
# Назначение: при потере интернета блокирует ping до этого роутера,
# чтобы MikroTik (gateway ping check) переключал маршрут на резервный.
#
# Установка:
#   Файлы в /opt/check-inet/
#   Симлинки: /usr/sbin/check-inet -> /opt/check-inet/check-inet.sh
#             /etc/init.d/check-inet -> /opt/check-inet/init.d/check-inet
#

CONF="/opt/check-inet/check-inet.conf"
LOG_TAG="check-inet"

# Загрузка конфига
if [ -f "$CONF" ]; then
    . "$CONF"
else
    # Дефолты если конфига нет
    CHECK_URL="http://connectivitycheck.gstatic.com/generate_204"
    CHECK_INTERVAL=10
    CHECK_TIMEOUT=5
    FAIL_THRESHOLD=2
    PASS_THRESHOLD=2
    MIKROTIK_SRC=""
    NFT_TABLE="check_inet"
fi

# ──────────────────────────────────────────────────────────────────────────────

BLOCKED=0
FAIL_COUNT=0
PASS_COUNT=0

log() {
    logger -t "$LOG_TAG" "$1"
}

# Проверка доступности интернета через HTTP 204
# Google возвращает 204 — провайдер при редиректе вернёт другой код
# Возвращает 0 если доступен, 1 если нет
check_internet() {
    code=$(curl -s --max-time "$CHECK_TIMEOUT" -o /dev/null -w "%{http_code}" "$CHECK_URL" 2>/dev/null)
    [ "$code" = "204" ]
}

# Инициализация таблицы nftables
init_chain() {
    # Создаём отдельную таблицу с chain, подключённым к input hook
    nft add table inet "$NFT_TABLE"
    nft add chain inet "$NFT_TABLE" input \
        { type filter hook input priority 0 \; policy accept \; } 2>/dev/null || true

    log "Инициализация: nft таблица inet/$NFT_TABLE готова"
}

block_ping() {
    if [ "$BLOCKED" -eq 0 ]; then
        # Сбрасываем цепочку и добавляем правило drop
        nft flush chain inet "$NFT_TABLE" input
        if [ -n "$MIKROTIK_SRC" ]; then
            nft add rule inet "$NFT_TABLE" input \
                ip saddr "$MIKROTIK_SRC" icmp type echo-request drop
        else
            nft add rule inet "$NFT_TABLE" input icmp type echo-request drop
        fi
        BLOCKED=1
        log "Интернет НЕДОСТУПЕН (код: $code) — ICMP заблокирован"
    fi
}

allow_ping() {
    if [ "$BLOCKED" -eq 1 ]; then
        nft flush chain inet "$NFT_TABLE" input
        BLOCKED=0
        log "Интернет ДОСТУПЕН (204) — ICMP разблокирован"
    fi
}

cleanup() {
    log "Завершение, удаляем nft таблицу inet/$NFT_TABLE..."
    nft delete table inet "$NFT_TABLE" 2>/dev/null || true
    exit 0
}

trap cleanup INT TERM

log "Запуск: проверяем $CHECK_URL каждые ${CHECK_INTERVAL}с (fail:${FAIL_THRESHOLD} pass:${PASS_THRESHOLD})"
init_chain

while true; do
    if check_internet; then
        FAIL_COUNT=0
        PASS_COUNT=$((PASS_COUNT + 1))
        [ "$PASS_COUNT" -ge "$PASS_THRESHOLD" ] && allow_ping
    else
        PASS_COUNT=0
        FAIL_COUNT=$((FAIL_COUNT + 1))
        log "Проверка не прошла (${FAIL_COUNT}/${FAIL_THRESHOLD})"
        [ "$FAIL_COUNT" -ge "$FAIL_THRESHOLD" ] && block_ping
    fi

    sleep "$CHECK_INTERVAL"
done
