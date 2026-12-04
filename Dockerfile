FROM php:8.2-apache

RUN apt-get update && apt-get install -y --no-install-recommends \
        libzip-dev libpng-dev libjpeg-dev libfreetype6-dev libicu-dev unzip \
        libmagickwand-dev \
    && docker-php-ext-configure gd --with-freetype --with-jpeg \
    && docker-php-ext-install pdo pdo_mysql mysqli gd zip intl bcmath exif opcache \
    && printf "\n" | pecl install imagick \
    && docker-php-ext-enable imagick \
    && a2enmod rewrite headers \
    && rm -rf /var/lib/apt/lists/*

# Allow .htaccess and silence ServerName warning
RUN sed -ri 's/AllowOverride None/AllowOverride All/g' /etc/apache2/apache2.conf \
    && echo "ServerName localhost" >> /etc/apache2/apache2.conf

# Render terminates HTTPS at its proxy: tell PHP the request is HTTPS
RUN printf 'SetEnvIf X-Forwarded-Proto "https" HTTPS=on\n' > /etc/apache2/conf-available/https-proxy.conf \
    && a2enconf https-proxy

# TEMPORARY: show PHP errors on the page (remove after the site works)
RUN printf 'display_errors=On\nerror_reporting=E_ALL\nlog_errors=On\n' > /usr/local/etc/php/conf.d/zz-debug.ini

# Render gives the port through the PORT variable
ENV PORT=10000
RUN sed -ri 's/Listen 80/Listen ${PORT}/' /etc/apache2/ports.conf \
    && sed -ri 's/<VirtualHost \*:80>/<VirtualHost *:${PORT}>/' /etc/apache2/sites-available/000-default.conf

COPY . /var/www/html/
RUN chown -R www-data:www-data /var/www/html

EXPOSE 10000
