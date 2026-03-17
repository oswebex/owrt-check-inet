#!/bin/sh /etc/rc.common
#
# /etc/init.d/check-inet
# Сервис блокировки ICMP при потере интернета (для MikroTik gateway check)
#
# Файл хранится в /opt/check-inet/
# Симлинк: /etc/init.d/check-inet -> /opt/check-inet/init.d/check-inet
#

USE_PROCD=1
START=95
STOP=10

SCRIPT="/opt/check-inet/check-inet.sh"
PIDFILE="/var/run/check-inet.pid"

start_service() {
    [ -x "$SCRIPT" ] || { echo "Скрипт $SCRIPT не найден или не исполняемый"; return 1; }

    procd_open_instance
    procd_set_param command "$SCRIPT"
    procd_set_param pidfile "$PIDFILE"
    procd_set_param respawn 3600 5 5   # порог/задержка/макс_перезапусков
    procd_set_param stdout 1
    procd_set_param stderr 1
    procd_close_instance
}

stop_service() {
    # При остановке снимаем правила nftables через сигнал TERM (trap в скрипте)
    local pid
    pid=$(cat "$PIDFILE" 2>/dev/null)
    if [ -n "$pid" ]; then
        kill -TERM "$pid" 2>/dev/null
        sleep 2
    fi
}

reload_service() {
    stop
    start
}
