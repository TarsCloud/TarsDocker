# Build with build-tarsc.py, which verifies both the archive and the executable.
FROM scratch
COPY tarsc /usr/local/bin/tarsc
WORKDIR /work
ENTRYPOINT ["/usr/local/bin/tarsc"]
