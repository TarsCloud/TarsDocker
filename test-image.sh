#!/usr/bin/env bash
# Run the TarsDemo suite against the exact local image produced by Buildx.
set -euo pipefail
image=${1:?local image required}
docker image inspect "$image" >/dev/null
network="tarsdemo-$$-$RANDOM"
docker network create "$network"
cleanup() {
    if [ "$?" -ne 0 ]; then
        docker logs --tail 120 "$network-framework" || true
    fi
    docker rm -fv "$network-node" "$network-framework" "$network-mysql" >/dev/null 2>&1 || true
    docker network rm "$network" >/dev/null
}
trap cleanup EXIT
address() {
    docker inspect -f '{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}' "$1"
}
# Use Docker's private address pool instead of a hard-coded public subnet.
docker run -d --network "$network" --name "$network-mysql" -e MYSQL_ROOT_PASSWORD=12345 mysql:5.6
db=$(address "$network-mysql")
for attempt in {1..60}; do
    if docker exec "$network-mysql" mysql --protocol=tcp -h127.0.0.1 -uroot -p12345 -e 'SELECT 1' >/dev/null 2>&1; then
        break
    fi
    if [ "$attempt" = 60 ]; then docker logs "$network-mysql"; exit 1; fi
    sleep 2
done
docker run -d --pull=never --network "$network" --name "$network-framework" \
    -e MYSQL_HOST="$db" -e MYSQL_ROOT_PASSWORD=12345 -e REBUILD=true -e INET=eth0 \
    -e TARS_WEB_UPLOAD=true -e TARS_ENABLE_LOGIN=false -e SLAVE=false "$image"
host=$(address "$network-framework")
test -n "$host"
timeout --kill-after=15s 10m docker run --network "$network" --name "$network-node" \
    -e PYTHONUNBUFFERED=1 -e WEB_HOST="http://$host:3000" -e MYSQL_HOST="$db" -e REBUILD_PROJECTS=false \
    tarscloud/tarsdemo:latest
