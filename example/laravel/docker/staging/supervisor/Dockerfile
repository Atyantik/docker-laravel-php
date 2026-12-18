FROM atyantik/laravel-php:8.4-bookworm

WORKDIR /var/www/app

RUN apt-get update -y && apt-get install -y netcat-openbsd wget supervisor && rm -rf /var/lib/apt/lists/*

COPY ./docker/staging/supervisor/supervisord.conf /etc/supervisord.conf
COPY ./docker/staging/supervisor/conf.d /etc/supervisor/conf.d
COPY ./docker/staging/php/local.ini /usr/local/etc/php/conf.d/local.ini
COPY ./docker/staging/php/opcache.blacklist /usr/local/etc/php/opcache.blacklist
COPY ./docker/staging/php/wait-for.sh /usr/bin/wait-for.sh
RUN chmod +x /usr/bin/wait-for.sh && mkdir -p /var/log/php && chown www-data:www-data /var/log/php

# The code belongs to root, so a break-in through PHP cannot change it.
COPY . /var/www/app
RUN COMPOSER_ALLOW_SUPERUSER=1 composer install --no-dev --optimize-autoloader --no-interaction

# Laravel only needs to write to these two folders.
RUN chown -R www-data:www-data storage bootstrap/cache

USER www-data

ENTRYPOINT ["/bin/sh", "./docker/staging/supervisor/entrypoint.sh"]
