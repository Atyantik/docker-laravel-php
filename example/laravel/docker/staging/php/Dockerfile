FROM atyantik/laravel-php:8.4-bookworm

WORKDIR /var/www/app

RUN apt-get update -y && apt-get install -y netcat-openbsd wget && rm -rf /var/lib/apt/lists/*

# Install Node.js 22
RUN set -uex; \
    apt-get update; \
    apt-get install -y ca-certificates curl gnupg; \
    mkdir -p /etc/apt/keyrings; \
    curl -fsSL https://deb.nodesource.com/gpgkey/nodesource-repo.gpg.key \
     | gpg --dearmor -o /etc/apt/keyrings/nodesource.gpg; \
    NODE_MAJOR=22; \
    echo "deb [signed-by=/etc/apt/keyrings/nodesource.gpg] https://deb.nodesource.com/node_$NODE_MAJOR.x nodistro main" \
     > /etc/apt/sources.list.d/nodesource.list; \
    apt-get -qy update; \
    apt-get -qy install nodejs; \
    rm -rf /var/lib/apt/lists/*

COPY ./docker/staging/php/local.ini /usr/local/etc/php/conf.d/local.ini
COPY ./docker/staging/php/opcache.blacklist /usr/local/etc/php/opcache.blacklist
COPY ./docker/staging/php/wait-for.sh /usr/bin/wait-for.sh
RUN chmod +x /usr/bin/wait-for.sh && mkdir -p /var/log/php && chown www-data:www-data /var/log/php

# The code belongs to root, so a break-in through PHP cannot change it.
COPY . /var/www/app
RUN COMPOSER_ALLOW_SUPERUSER=1 composer install --no-dev --optimize-autoloader --no-interaction
RUN npm install && npm run build && rm -rf node_modules

# Laravel only needs to write to these two folders.
RUN chown -R www-data:www-data storage bootstrap/cache

USER www-data

ENTRYPOINT ["/bin/sh", "./docker/staging/php/entrypoint.sh"]
CMD ["php-fpm"]
