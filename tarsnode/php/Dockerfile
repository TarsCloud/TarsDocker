FROM docker:19.03 AS idocker
RUN mv $(command -v  docker) /tmp/docker

FROM ubuntu:20.04

WORKDIR /root/

# -- env settings
ENV SWOOLE_VERSION=v4.4.16 

ENV DEBIAN_FRONTEND=noninteractive

#intall php tars
RUN apt update && apt install -y curl unzip php php-dev php-cli php-gd php-curl php-mysql \
    php-zip php-fileinfo php-redis php-mbstring tzdata git make wget \
    build-essential libmcrypt-dev php-pear

RUN rm /bin/sh && ln -s /bin/bash /bin/sh
COPY --from=idocker /tmp/docker /usr/local/bin/docker
# Use the PHP release directly. The umbrella repository can pin older tools.
ARG PHP_TAG=tarsc-v1.1.2
RUN mkdir -p /root/Tars \
    && git clone --depth 1 --branch "$PHP_TAG" https://github.com/TarsPHP/TarsPHP.git /root/Tars/php \
    && git -C /root/Tars/php submodule update --init --depth 1 tars-extension tars2php \
    #intall PHP Tars module
    && cd /root/Tars/php/tars-extension/ && phpize \
    && ./configure --enable-phptars && make && make install \
    && echo "extension=phptars.so" > /etc/php/7.4/cli/conf.d/10-phptars.ini \
    # Install PHP swoole module
    && cd /root && git clone https://github.com/swoole/swoole \
    && cd /root/swoole && git checkout $SWOOLE_VERSION \
    && cd /root/swoole \
    && phpize && ./configure --with-php-config=/usr/bin/php-config \
    && make \
    && make install \
    && echo "extension=swoole.so" > /etc/php/7.4/cli/conf.d/20-swoole.ini \
    # Do somethine clean
    && cd /root && rm -rf swoole \
    && mkdir -p /root/phptars \
    && cp -R /root/Tars/php/tars2php/src /root/Tars/php/tars2php/scripts /root/Tars/php/tars2php/tarsc.lock /root/phptars/ \
    && sh /root/phptars/scripts/install-tarsc.sh \
    && ln -s src/tars2php.php /root/phptars/tars2php.php

# copy source
COPY entrypoint.sh /sbin/

RUN chmod 755 /sbin/entrypoint.sh

ENTRYPOINT [ "/sbin/entrypoint.sh" ]
