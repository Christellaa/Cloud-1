FROM phpmyadmin:5-fpm-alpine

RUN touch /etc/phpmyadmin/config.secret.inc.php \
    && chmod 644 /etc/phpmyadmin/*

RUN apk add --no-cache fcgi=2.4.11-r0 \
    && echo 'ping.path = /ping' >> /usr/local/etc/php-fpm.d/www.conf