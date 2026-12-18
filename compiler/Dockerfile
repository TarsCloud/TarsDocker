# GCC 11 is required by the bundled MySQL client. Keep the PHP 7.4 runtime.
FROM gcc:11-bullseye@sha256:63aaebc5db8930a70241051619cba77781a5466fb3e4dc99d2ff3b752cb715f2 AS gcc11
RUN rm -rf /usr/local/go /usr/local/lib/go /usr/local/lib64/go /usr/local/bin/gccgo

# MySQL needs CMake >= 3.17.5 and still uses policies removed in CMake 4.
FROM python:3.11-slim-bookworm AS cmake3
RUN pip install --no-cache-dir --only-binary=:all: --target /tools cmake==3.31.6

# Keep the historical PHP 7.4, JDK 8, Docker, Helm and kubectl toolchain.
# Pin the last multi-arch SDK by digest so publishing latest cannot change the base.
FROM golang:1.25-bookworm AS go
FROM node:22-bullseye AS node
# The old ARM64 toolchain included an x86 kubectl. Install native clients.
FROM node AS clients
ARG TARGETARCH
RUN set -eu; \
    case "$TARGETARCH" in \
      amd64) kubectl_sha=d283552d3ef3b0fd47c08953414e1e73897a1b3f88c8a520bb2e7de4e37e96f3; \
             helm_sha=6cd6cad4b97e10c33c978ff3ac97bb42b68f79766f1d2284cfd62ec04cd177f4 ;; \
      arm64) kubectl_sha=d479febfb2e967bd86240b5c0b841e40e39e1ef610afd6f224281a23318c13dc; \
             helm_sha=57875be56f981d11957205986a57c07432e54d0b282624d68b1aeac16be70704 ;; \
      *) exit 1 ;; \
    esac; \
    mkdir /clients; \
    curl -fsSL --retry 3 "https://dl.k8s.io/release/v1.20.15/bin/linux/$TARGETARCH/kubectl" -o /clients/kubectl; \
    curl -fsSL --retry 3 "https://get.helm.sh/helm-v3.7.1-linux-$TARGETARCH.tar.gz" -o helm.tgz; \
    echo "$kubectl_sha  /clients/kubectl" | sha256sum -c -; \
    echo "$helm_sha  helm.tgz" | sha256sum -c -; \
    tar -xzf helm.tgz --strip-components=1 -C /clients "linux-$TARGETARCH/helm"; \
    chmod 755 /clients/*

FROM tarscloud/compiler@sha256:65607fb4595112daa8c06d49de0e37b1c4fa1210acc941c2b0286cfb442d11b4

COPY --from=cmake3 /tools/cmake/data/ /opt/cmake/
ARG BRANCH=v3.0.25
ARG PHP_EXTENSION_TAG=0.1.3
ENV PATH=/opt/cmake/bin:/go/bin:/usr/local/openjdk-8/bin:/usr/local/go/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
# Refresh the archive keyring from the maintained Bullseye stage before apt.
COPY --from=node /usr/share/keyrings/debian-archive-keyring.gpg /usr/share/keyrings/debian-archive-keyring.gpg
RUN echo 'deb [signed-by=/usr/share/keyrings/debian-archive-keyring.gpg] https://deb.debian.org/debian bullseye main' > /etc/apt/sources.list \
    && apt-get -o Acquire::Retries=3 update --error-on=any \
    && apt-get install -y --no-install-recommends libncurses-dev libtirpc-dev \
    && rm -rf /var/lib/apt/lists/*
RUN rm -rf /usr/local/go /usr/local/tars/cpp /go/bin/tars2go /go/bin/tarsgo
COPY --from=go /usr/local/go /usr/local/go
COPY --from=node /usr/bin/unzip /usr/local/bin/unzip
COPY --from=node /usr/local/bin/node /usr/local/bin/node
COPY --from=node /usr/local/lib/node_modules/npm /usr/local/lib/node_modules/npm

RUN set -eu; \
    git clone --depth 1 --branch "$PHP_EXTENSION_TAG" https://github.com/TarsPHP/tars-extension.git /tmp/extension; \
    cd /tmp/extension; phpize; ./configure --enable-phptars; make -j4; make install; \
    cd /; rm -rf /tmp/extension

RUN git clone --depth 1 --branch v4.8.13 https://github.com/swoole/swoole-src.git /tmp/swoole \
    && cd /tmp/swoole && phpize && ./configure && make -j4 && make install \
    && php -m | grep -ix phptars && php -m | grep -ix swoole && cd / && rm -rf /tmp/swoole

RUN go install github.com/TarsCloud/TarsGo/tars/tools/tarsgo@v1.3.6 \
    && go clean -cache -modcache

COPY --from=gcc11 /usr/local/ /usr/local/
ENV CC=/usr/local/bin/gcc CXX=/usr/local/bin/g++
RUN printf '%s\n' /usr/local/lib64 /usr/local/lib > /etc/ld.so.conf.d/000-gcc.conf \
    && ldconfig && "$CXX" --version && cmake --version

RUN git clone --branch "$BRANCH" --depth 1 --recursive https://github.com/TarsCloud/TarsCpp.git /tmp/TarsCpp \
    && cd /tmp/TarsCpp \
    && sh scripts/install-tarsc.sh \
    && cmake -S . -B build \
    && cmake --build build --parallel 4 \
    && cmake --install build \
    && cp /usr/local/tars/cpp/tools/tars2cpp /usr/local/bin/tarsc \
    && ln -f /usr/local/bin/tarsc /usr/local/bin/tars2go \
    && ln -f /usr/local/bin/tarsc /go/bin/tars2go \
    && cd / && rm -rf /tmp/TarsCpp

COPY --from=clients /clients/ /usr/local/bin/
RUN tarsc --version && tars2go --version && /usr/local/tars/cpp/tools/tars2node --version \
    && docker --version && kubectl version --client && helm version && node --version && npm --version && go version

CMD ["/bin/start.sh"]
