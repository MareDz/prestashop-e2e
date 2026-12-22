# PrestaShop 8.2.9 image, built by us, with nothing fetched from PrestaShop's side.
#
# Merged from the fork MareDz/PrestaDocker (commit 5351c05):
#   base/images/8.1-apache/Dockerfile   -> first part (PHP, Apache, scripts)
#   images/8.2.9/8.1-apache/Dockerfile  -> second part (PrestaShop zip)
# Differences from the original:
#   - the PHP base image is chosen with PHP_IMAGE (defaults to our copy in GHCR)
#   - the zip is downloaded from our GitHub Release and its SHA256 is verified
#
# Manual build: docker compose build prestashop

ARG PHP_IMAGE=ghcr.io/maredz/php:8.1-apache-bookworm
FROM ${PHP_IMAGE}
LABEL maintainer="PrestaShop Core Team <coreteam@prestashop.com>"

ENV PS_DOMAIN="<to be defined>" \
DB_SERVER="<to be defined>" \
DB_PORT=3306 \
DB_NAME=prestashop \
DB_USER=root \
DB_PASSWD=admin \
DB_PREFIX=ps_ \
ADMIN_MAIL=demo@prestashop.com \
ADMIN_PASSWD=prestashop_demo \
PS_LANGUAGE=en \
PS_COUNTRY=GB \
PS_ALL_LANGUAGES=0 \
PS_INSTALL_AUTO=0 \
PS_ERASE_DB=0 \
PS_INSTALL_DB=0 \
PS_DEV_MODE=0 \
PS_HOST_MODE=0 \
PS_DEMO_MODE=0 \
PS_ENABLE_SSL=0 \
PS_HANDLE_DYNAMIC_DOMAIN=0 \
PS_FOLDER_ADMIN=admin \
PS_FOLDER_INSTALL=install

RUN apt-get update \
    && apt-get install -y libmcrypt-dev \
        libjpeg62-turbo-dev \
        libpng-dev \
        libwebp-dev \
        libfreetype6-dev \
        libxml2-dev \
        libicu-dev \
        libzip-dev \
        default-mysql-client \
        wget \
        unzip \
        libonig-dev \
    && rm -rf /var/lib/apt/lists/*

RUN if [[ "$(cat /etc/os-release)" == *"bookworm"* ]]; then apt-get update \
    && apt-get install -y libpcre3-dev \
    && rm -rf /var/lib/apt/lists/*; fi

RUN docker-php-ext-configure gd --with-freetype=/usr/include/ --with-jpeg=/usr/include/ --with-webp=/usr/include
RUN docker-php-ext-install iconv intl pdo_mysql mbstring soap gd zip bcmath

RUN docker-php-source extract \
    && if [ -d "/usr/src/php/ext/mysql" ]; then docker-php-ext-install mysql; fi \
    && if [ -d "/usr/src/php/ext/mcrypt" ]; then docker-php-ext-install mcrypt; fi \
    && if [ -d "/usr/src/php/ext/opcache" ]; then docker-php-ext-install opcache; fi \
    && docker-php-source delete

# Prepare install and CMD script
COPY config_files/ps-extractor.sh config_files/docker_run.sh config_files/docker_nightly_run.sh config_files/docker_branch_run.sh /tmp/

# If handle dynamic domain
COPY config_files/docker_updt_ps_domains.php /tmp/

# PHP env for dev / demo modes
COPY config_files/defines_custom.inc.php /tmp/
RUN chown www-data:www-data /tmp/defines_custom.inc.php

# Apache configuration
RUN if [ -x "$(command -v apache2-foreground)" ]; then a2enmod rewrite headers; fi

# PHP configuration
COPY config_files/php.ini /usr/local/etc/php/

# --- PrestaShop 8.2.9 ---
ENV PS_VERSION=8.2.9
ARG PS_ZIP_URL=https://github.com/MareDz/prestashop-e2e/releases/download/prestashop-8.2.9/prestashop-8.2.9.zip
ARG PS_ZIP_SHA256=fdf5c1134404369d765a9f8c611af63da0d176c2d316a12f7725a84bd6bedf0d

RUN wget -q -O /tmp/prestashop.zip "$PS_ZIP_URL" \
	&& echo "$PS_ZIP_SHA256  /tmp/prestashop.zip" | sha256sum -c - \
	&& mkdir -p /tmp/data-ps \
	&& unzip -q /tmp/prestashop.zip -d /tmp/data-ps/ \
	&& bash /tmp/ps-extractor.sh /tmp/data-ps \
	&& rm /tmp/prestashop.zip

# Run
CMD ["/tmp/docker_run.sh"]
