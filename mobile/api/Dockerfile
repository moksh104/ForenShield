FROM php:8.3-apache

# Install system packages & PostgreSQL PHP extension
RUN apt-get update && apt-get install -y --no-install-recommends \
        libpq-dev \
        libzip-dev \
        unzip \
        git \
    && docker-php-ext-install pdo_pgsql pgsql \
    && a2enmod rewrite headers remoteip \
    && rm -rf /var/lib/apt/lists/*

# Install Composer
COPY --from=composer:2 /usr/bin/composer /usr/bin/composer

WORKDIR /var/www/html

# Install PHP dependencies first for better layer caching
COPY composer.json composer.lock ./
RUN composer install --no-dev --optimize-autoloader --no-interaction

# Install hardened Apache configuration
COPY docker/apache.conf /etc/apache2/conf-available/forenshield.conf
RUN a2enconf forenshield

# Copy application files (excludes .env and test artifacts via .dockerignore)
COPY . .

# Harden PHP runtime settings
RUN { \
      echo "display_errors=Off"; \
      echo "display_startup_errors=Off"; \
      echo "log_errors=On"; \
      echo "upload_max_filesize=10M"; \
      echo "post_max_size=12M"; \
    } > /usr/local/etc/php/conf.d/forenshield.ini \
    && sed -i 's/AllowOverride None/AllowOverride All/g' /etc/apache2/apache2.conf

EXPOSE 80
