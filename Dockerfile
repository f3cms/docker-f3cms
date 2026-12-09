# syntax=docker/dockerfile:1
ARG     PHP_VERSION=8.3
FROM    php:${PHP_VERSION}-fpm

ENV     PHPREDIS_VERSION="6.2.0" \
        LC_ALL=C.UTF-8 \
        LANG=en_US.UTF-8 \
        LANGUAGE=en_US.UTF-8

ADD     http://downloads3.ioncube.com/loader_downloads/ioncube_loaders_lin_x86-64.tar.gz /tmp/
ADD     https://github.com/phpredis/phpredis/archive/${PHPREDIS_VERSION}.tar.gz /tmp/

# 合併系統依賴安裝、語系設定與擴充套件編譯，並於同層清理快取
RUN apt-get update && apt-get install -y --no-install-recommends \
        apt-utils locales openssl git gnupg2 \
        libicu-dev libxml2-dev libxslt-dev \
        libfreetype6-dev libjpeg62-turbo-dev libpng-dev libgd-dev libmagickwand-dev \
        libgmp-dev libzip-dev zip libbz2-dev zlib1g-dev \
        libmemcached-dev libmemcached11 libssh2-1-dev \
    && dpkg-reconfigure locales \
    && locale-gen C.UTF-8 \
    && /usr/sbin/update-locale LANG=C.UTF-8 \
    && echo 'en_US.UTF-8 UTF-8' >> /etc/locale.gen && locale-gen \
    && ln -s /usr/include/x86_64-linux-gnu/gmp.h /usr/include/gmp.h \
    && docker-php-ext-configure intl \
    && docker-php-ext-configure gd --prefix=/usr --with-jpeg --with-webp --with-xpm --with-freetype \
    && docker-php-ext-install -j$(nproc) \
        intl xsl gd exif mysqli pdo_mysql gettext gmp bcmath zip bz2 \
        soap sockets calendar sysvmsg sysvsem sysvshm \
    && pecl install imagick redis-7.4.3 xdebug-3.4.0 memcached-3.2.0 \
    && docker-php-ext-enable imagick \
    && cd /tmp && git clone https://github.com/php/pecl-networking-ssh2.git && cd pecl-networking-ssh2 \
    && phpize && ./configure && make && make install \
    && echo "extension=ssh2.so" > /usr/local/etc/php/conf.d/ext-ssh2.ini \
    && curl -sS https://getcomposer.org/installer | php -- --install-dir=/usr/local/bin --filename=composer \
    && apt-get clean \
    && rm -rf /var/lib/apt/lists/* /tmp/* /var/tmp/* /var/cache/*

USER www-data
WORKDIR /var/www
CMD ["php-fpm"]
