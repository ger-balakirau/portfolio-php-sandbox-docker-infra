ARG PHP_VERSION=8.4
ARG HOST_UID=1000
ARG HOST_GID=1000

FROM mlocati/php-extension-installer:2 AS extension-installer

FROM php:${PHP_VERSION}-fpm

ARG HOST_UID=1000
ARG HOST_GID=1000

COPY --from=extension-installer /usr/bin/install-php-extensions /usr/local/bin/install-php-extensions
COPY --from=composer:2 /usr/bin/composer /usr/local/bin/composer

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        git \
        curl \
        unzip \
        zip \
        default-mysql-client \
        libicu-dev \
        libzip-dev \
    && install-php-extensions \
        mysqli \
        pdo_mysql \
        intl \
        mbstring \
        zip \
        opcache \
        gd \
    && if getent group app >/dev/null; then groupdel app; fi \
    && groupadd -o --gid "${HOST_GID}" app \
    && if id -u app >/dev/null 2>&1; then userdel -r app || true; fi \
    && useradd -o --uid "${HOST_UID}" --gid "${HOST_GID}" --create-home --shell /bin/bash app \
    && mkdir -p /var/www/html \
    && chown -R "${HOST_UID}:${HOST_GID}" /var/www/html \
    && chown -R "${HOST_UID}:${HOST_GID}" /home/app \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /var/www/html
EXPOSE 9000

USER app

CMD ["php-fpm", "-F"]
