FROM ubuntu:20.04

WORKDIR /root/

ENV GOPATH=/usr/local/go
ENV DEBIAN_FRONTEND=noninteractive
ENV SWOOLE_VERSION=v4.4.16 
# Install
RUN apt update 

RUN apt install -y mysql-client git build-essential unzip make golang cmake python3 \
    && apt install -y libprotobuf-dev libprotobuf-c-dev zlib1g-dev libssl-dev \
    && apt install -y curl wget net-tools iproute2 \
    #intall php tars
    && apt install -y php php-dev php-cli php-gd php-curl php-mysql \
    && apt install -y php-zip php-fileinfo php-redis php-mbstring tzdata git make wget \
    && apt install -y build-essential libmcrypt-dev php-pear \
    # Get and install nodejs
    && apt install -y npm \
    && npm install -g pm2 n \
    && n install v16.13.0 \
    # Get and install JDK
    && apt install -y openjdk-11-jdk \
    && apt clean \
    && rm -rf /var/cache/apt

RUN rm /bin/sh && ln -s /bin/bash /bin/sh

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
