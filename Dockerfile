# Используем официальный образ certbot с плагином для Cloudflare
FROM certbot/dns-cloudflare:latest

# Устанавливаем зависимости:
#   openssl    – для возможной генерации dhparam
#   socat      – для отправки команд в HAProxy Runtime API
RUN apk add --no-cache openssl socat

# Создаём рабочие каталоги
WORKDIR /app

# Копируем скрипт обновления и docker-entrypoint
COPY certbot/renew.sh /app/renew.sh
COPY certbot/update-haproxy.sh /app/update-haproxy.sh
COPY certbot/healthcheck.sh /app/healthcheck.sh
COPY docker-entrypoint.sh /app/docker-entrypoint.sh

# Делаем скрипты исполняемыми
RUN chmod +x /app/renew.sh /app/update-haproxy.sh /app/healthcheck.sh /app/docker-entrypoint.sh

# Healthcheck живёт в образе, а не в compose: одно место правды, без дрейфа между окружениями.
# start-period покрывает первичную выдачу (DNS propagation 60 с + ожидание HAProxy).
HEALTHCHECK --interval=20s --timeout=5s --start-period=300s --retries=3 CMD ["/app/healthcheck.sh"]

# Точка входа — наш entrypoint
ENTRYPOINT ["/app/docker-entrypoint.sh"]
