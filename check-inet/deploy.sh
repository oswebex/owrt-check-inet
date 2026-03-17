#!/bin/sh
#
# deploy.sh — копирование файлов check-inet на OpenWrt через SSH + tar pipe
#
# Использование:
#   ./deploy.sh root@192.168.1.1
#   ./deploy.sh root@192.168.1.1 --port 2222
#

set -e

SSH_TARGET="$1"; shift
SSH_PORT=22

while [ $# -gt 0 ]; do
    case "$1" in
        --port|-p) SSH_PORT="$2"; shift 2 ;;
        *) echo "Неизвестный аргумент: $1" >&2; exit 1 ;;
    esac
done

REMOTE_DIR="/opt/check-inet"
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
SSH="ssh -p $SSH_PORT"

die() { echo "ОШИБКА: $1" >&2; exit 1; }

[ -n "$SSH_TARGET" ] || die "Укажите SSH-хост: $0 user@host [--port PORT]"

echo "==> Копируем файлы на $SSH_TARGET:$SSH_PORT:$REMOTE_DIR ..."

$SSH "$SSH_TARGET" "mkdir -p $REMOTE_DIR"
tar -C "$SCRIPT_DIR" -czf - . | $SSH "$SSH_TARGET" "tar -xzf - -C $REMOTE_DIR"

echo ""
echo "Готово: $REMOTE_DIR"
echo "  ssh $SSH_TARGET 'sh $REMOTE_DIR/install.sh'"
