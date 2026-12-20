#!/bin/sh
# Healthcheck certbot-контейнера. Здоров, если:
#   1. pem собран;
#   2. до окончания сертификата больше 7 дней (certbot начинает продление за 30,
#      так что меньше 7 = продление застряло, а не «ещё не время»);
#   3. HAProxy реально держит serial этого pem в памяти, а не просто файл лежит на диске.

PEM="/etc/letsencrypt/live/$DOMAIN_NAME/haproxy.pem"
SOCK="/var/run/haproxy/haproxy.sock"

[ -n "$DOMAIN_NAME" ] || exit 1
[ -s "$PEM" ] || exit 1
openssl x509 -in "$PEM" -noout -checkend 604800 >/dev/null 2>&1 || exit 1

# Serial в одном формате: HEX в верхнем регистре без ведущих нулей
DISK=$(openssl x509 -in "$PEM" -noout -serial 2>/dev/null \
    | cut -d= -f2 | tr 'a-f' 'A-F' | sed 's/^0*//')
[ -n "$DISK" ] || exit 1

MEM=$(printf 'show ssl cert %s\n' "$PEM" \
    | socat -T 3 "UNIX-CONNECT:$SOCK" - 2>/dev/null \
    | awk '/^Serial:/ {print $2; exit}' | tr 'a-f' 'A-F' | sed 's/^0*//')

[ "$DISK" = "$MEM" ]
