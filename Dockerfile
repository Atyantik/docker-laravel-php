# PHP 8.3 and newer. Use scripts/build.sh, which passes PHP_VERSION from versions.json.
ARG PHP_VERSION
FROM php:${PHP_VERSION}-fpm-bookworm

COPY versions.json docker/install-extras.sh /usr/local/src/laravel-php/

RUN set -eu; \
    apt-get update; \
    apt-get upgrade -y; \
    apt-get install -y --no-install-recommends \
        $PHPIZE_DEPS \
        cmake \
        wget \
        git \
        libfreetype6-dev \
        libfontconfig1-dev \
        libpng-dev \
        libjpeg-dev \
        libc-dev \
        jpegoptim optipng pngquant gifsicle \
        unzip \
        curl \
        libzip-dev \
        libpq-dev \
        pkg-config \
        libssl-dev \
        zlib1g zlib1g-dev \
        libxml2-dev \
        libonig-dev \
        libmemcached-dev \
        libgmp-dev \
        libsqlite3-dev \
        postgresql-client \
        graphviz \
        libmagickwand-dev \
        imagemagick; \
    docker-php-ext-configure gd --with-freetype=/usr/include/ --with-jpeg=/usr/include/; \
    docker-php-ext-install \
        gd \
        pcntl \
        pdo_mysql \
        pdo_pgsql \
        pdo_sqlite \
        mbstring \
        mysqli \
        exif \
        zip \
        intl \
        soap \
        gmp; \
    # OPcache is part of PHP itself from 8.5.
    if php -r 'exit(PHP_VERSION_ID < 80500 ? 0 : 1);'; then docker-php-ext-install opcache; fi; \
    bash /usr/local/src/laravel-php/install-extras.sh extensions tools; \
    apt-get remove --purge -y $PHPIZE_DEPS; \
    apt-get autoremove -y; \
    apt-get clean; \
    rm -rf /var/lib/apt/lists/* /tmp/*

# Let any user run Composer
RUN mkdir -p /.composer/ && chmod -R 777 /.composer/

EXPOSE 9000

CMD ["php-fpm"]
