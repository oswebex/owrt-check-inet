# check-inet — установка на OpenWrt

## Структура файлов

```
/opt/check-inet/
├── check-inet.sh       # основной демон
└── check-inet.conf     # конфигурация

/etc/init.d/check-inet  # симлинк → /opt/check-inet/init.d/check-inet
/usr/sbin/check-inet    # симлинк → /opt/check-inet/check-inet.sh  (опционально)
```

## Установка

```sh
# 1. Создать директорию
mkdir -p /opt/check-inet

# 2. Скопировать файлы (или через scp/sftp)
scp opt/check-inet/check-inet.sh  root@router:/opt/check-inet/
scp opt/check-inet/check-inet.conf root@router:/opt/check-inet/
scp etc/init.d/check-inet          root@router:/etc/init.d/

# 3. Сделать исполняемыми
chmod +x /opt/check-inet/check-inet.sh
chmod +x /etc/init.d/check-inet

# 4. (Рекомендуется) Установить netcat для точной проверки TCP-порта
opkg update && opkg install netcat

# 5. Включить автозапуск и запустить
/etc/init.d/check-inet enable
/etc/init.d/check-inet start
```

## Конфигурация (/opt/check-inet/check-inet.conf)

| Параметр | По умолчанию | Описание |
|---|---|---|
| `CHECK_HOST` | `8.8.8.8` | IP для проверки доступа |
| `CHECK_PORT` | `53` | Порт для проверки |
| `CHECK_INTERVAL` | `10` | Интервал проверок (сек) |
| `CHECK_TIMEOUT` | `5` | Таймаут ожидания (сек) |
| `FAIL_THRESHOLD` | `2` | Провалов до блокировки ICMP |
| `PASS_THRESHOLD` | `2` | Успехов до разблокировки ICMP |
| `MIKROTIK_SRC` | `` | IP MikroTik (пусто = блокировать для всех) |
| `NFT_TABLE` | `check_inet` | Имя таблицы nftables |

## MikroTik — настройка gateway check

На MikroTik в маршруте через OpenWrt:
```
/ip route
add dst-address=0.0.0.0/0 gateway=<OpenWrt-IP> check-gateway=ping
```

При потере интернета:
1. OpenWrt перестаёт отвечать на ping
2. MikroTik помечает маршрут как недоступный
3. MikroTik переключается на резервный маршрут

## Управление

```sh
/etc/init.d/check-inet start
/etc/init.d/check-inet stop
/etc/init.d/check-inet restart
/etc/init.d/check-inet status

# Логи
logread | grep check-inet
```

## Диагностика

```sh
# Проверить nftables таблицу
nft list table inet check_inet

# Ручная проверка доступности
nc -z -w 5 8.8.8.8 53 && echo OK || echo FAIL
nslookup -timeout=5 google.com 8.8.8.8
```
