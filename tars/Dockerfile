# GCC 11 is required by the bundled MySQL client. Keep the PHP 7.4 runtime.
FROM gcc:11-bullseye@sha256:63aaebc5db8930a70241051619cba77781a5466fb3e4dc99d2ff3b752cb715f2 AS gcc11
RUN rm -rf /usr/local/go /usr/local/lib/go /usr/local/lib64/go /usr/local/bin/gccgo

# MySQL needs CMake >= 3.17.5 and still uses policies removed in CMake 4.
FROM python:3.11-slim-bookworm AS cmake3
RUN pip install --no-cache-dir --only-binary=:all: --target /tools cmake==3.31.6

FROM docker:19.03 AS idocker
RUN mv $(command -v  docker) /tmp/docker

FROM ubuntu:20.04

ARG FRAMEWORK_TAG=master
ARG WEB_TAG=master

COPY --from=cmake3 /tools/cmake/data/ /opt/cmake/
ENV PATH=/opt/cmake/bin:$PATH
WORKDIR /root/

ENV TARS_INSTALL  /usr/local/tars/cpp/deploy

ENV GOPATH=/usr/local/go
ENV DEBIAN_FRONTEND=noninteractive
ENV SWOOLE_VERSION=v4.4.16 
# Install
RUN apt update 

COPY --from=idocker /tmp/docker /usr/local/bin/docker

RUN apt install -y mysql-client git build-essential unzip make golang libtirpc-dev libncurses-dev cmake python3 \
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
    && apt clean

RUN apt install -y python3 python3-pip maven \
    && pip3 install requests \
    && apt clean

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

# # Install tars go
# RUN go get github.com/TarsCloud/TarsGo/tars \
#     && go install github.com/TarsCloud/TarsGo/tars/tools/tars2go@latest               \
#     && go install github.com/TarsCloud/TarsGo/tars/tools/tarsgo@latest

# RUN go env -w GO111MODULE=on

COPY --from=gcc11 /usr/local/ /usr/local/
ENV CC=/usr/local/bin/gcc CXX=/usr/local/bin/g++
RUN printf '%s\n' /usr/local/lib64 /usr/local/lib > /etc/ld.so.conf.d/000-gcc.conf \
    && ldconfig && "$CXX" --version && cmake --version

RUN mkdir -p /root/Tars && cd /root/Tars && git clone https://github.com/TarsCloud/TarsFramework framework --recursive && cd framework && git checkout $FRAMEWORK_TAG && git submodule update --init --recursive
RUN cd /root/Tars && git clone https://github.com/TarsCloud/TarsWeb web && cd web && git checkout $WEB_TAG 

# Ship tarsnode to older hosts without requiring the build image’s GCC runtime.
# The bundled MySQL client loads legacy server authentication at runtime.
ENV LIBMYSQL_PLUGIN_DIR=/usr/local/tars/cpp/thirdparty/lib/plugin
RUN cd /root/Tars/framework/build/ \
    && if [ -f ../tarscpp/scripts/install-tarsc.sh ]; then sh ../tarscpp/scripts/install-tarsc.sh; fi \
    && cmake -DCMAKE_EXE_LINKER_FLAGS="-static-libstdc++ -static-libgcc" .. && make -j4 && make install \
    && mysql_build=$(echo mysql-client-*/src/ADD_mysqlclient-build) \
    && cmake -DWITH_AUTHENTICATION_CLIENT_PLUGINS=ON "$mysql_build" \
    && cmake --build "$mysql_build" --target mysql_native_password --parallel 4 \
    && install -D -m 755 "$(find "$mysql_build" -name mysql_native_password.so -type f -print -quit)" "$LIBMYSQL_PLUGIN_DIR/mysql_native_password.so" \
    && cp -rf /root/Tars/web /usr/local/tars/cpp/deploy/ \
    && rm -rf /root/Tars

RUN /usr/local/tars/cpp/deploy/tar-server.sh

ENTRYPOINT [ "/usr/local/tars/cpp/deploy/docker-init.sh" ]

#web
EXPOSE 3000
#tarslog
EXPOSE 18993
#tarspatch
EXPOSE 18793
#tarsqueryproperty
EXPOSE 18693
#tarsconfig
EXPOSE 18193
#tarsnotify
EXPOSE 18593
#tarsproperty
EXPOSE 18493
#tarsquerystat
EXPOSE 18393
#tarsstat
EXPOSE 18293
#tarsAdminRegistry
EXPOSE 12000
#tarsnode
EXPOSE 19385
#tarsregistry
EXPOSE 17890
EXPOSE 17891
