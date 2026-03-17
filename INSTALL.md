# check-inet

Сервис для OpenWrt, который блокирует ICMP (ping) когда пропадает доступ в интернет.
Используется чтобы MikroTik через **gateway ping check** автоматически переключал маршрут на резервный канал.

## Как это работает

```
MikroTik → ping → OpenWrt (gateway IP)
                      ↓
              [curl generate_204]
              ✓ HTTP 204  → отвечает на ping → маршрут активен
              ✗ иной код  → DROP ICMP        → маршрут неактивен → failover
```

Проверка идёт через `http://connectivitycheck.gstatic.com/generate_204` — стандартный эндпоинт Android/Chrome для определения наличия интернета. Возвращает `204` если всё ок. При редиректе провайдера на страницу оплаты вернётся другой код — сервис это корректно обработает.

## Структура файлов

```
/opt/check-inet/
├── check-inet.sh    # демон
├── check-inet.conf  # конфигурация
├── init.d           # procd init-скрипт
├── install.sh
├── uninstall.sh
└── deploy.sh        # деплой через SSH + tar pipe

/etc/init.d/check-inet  → /opt/check-inet/init.d
/usr/sbin/check-inet    → /opt/check-inet/check-inet.sh
```

## Деплой и установка

```sh
# С машины разработчика — скопировать файлы на роутер
./deploy.sh root@192.168.1.1
./deploy.sh root@192.168.1.1 --port 2222   # если SSH на нестандартном порту

# На роутере — установить
sh /opt/check-inet/install.sh
```

## Конфигурация

`/opt/check-inet/check-inet.conf`

| Параметр | По умолчанию | Описание |
|---|---|---|
| `CHECK_URL` | `http://connectivitycheck.gstatic.com/generate_204` | URL проверки (ожидаем HTTP 204) |
| `CHECK_INTERVAL` | `10` | Интервал между проверками (сек) |
| `CHECK_TIMEOUT` | `5` | Таймаут curl (сек) |
| `FAIL_THRESHOLD` | `2` | Провалов подряд до блокировки ICMP |
| `PASS_THRESHOLD` | `2` | Успехов подряд до разблокировки ICMP |
| `MIKROTIK_SRC` | `` | IP MikroTik (пусто = блокировать для всех) |
| `NFT_TABLE` | `check_inet` | Имя таблицы nftables |

## MikroTik

```
/ip route
add dst-address=0.0.0.0/0 gateway=<OpenWrt-IP> check-gateway=ping
```

## Управление

```sh
/etc/init.d/check-inet start
/etc/init.d/check-inet stop
/etc/init.d/check-inet restart

# Логи
logread | grep check-inet
```

## Диагностика

```sh
# Статус nftables
nft list table inet check_inet

# Ручная проверка
curl -s --max-time 5 -o /dev/null -w "%{http_code}" http://connectivitycheck.gstatic.com/generate_204

# Удалить
sh /opt/check-inet/uninstall.sh
```
