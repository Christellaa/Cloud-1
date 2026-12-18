FROM wordpress:php8.6-fpm-alpine

RUN apk add --no-cache fcgi \
    && echo 'ping.path = /ping' >> /usr/local/etc/php-fpm.d/www.conf