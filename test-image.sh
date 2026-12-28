#!/usr/bin/env bash
# Run the TarsDemo suite against the exact local image produced by Buildx.
set -euo pipefail
image=${1:?local image required}
docker image inspect "$image" >/dev/null
network="tarsdemo-$$-$RANDOM"
tmp=$(mktemp -d)
docker network create "$network"
cleanup() {
    if [ "$?" -ne 0 ]; then
        docker logs --tail 120 "$network-framework" || true
    fi
    rm -rf "$tmp"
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
# TarsDemo reports activation before the HTTP listener is ready. Retry only
# connection establishment for ping GETs, never responses or deployment POSTs.
docker create --network "$network" --name "$network-node" \
    -e PYTHONUNBUFFERED=1 -e WEB_HOST="http://$host:3000" -e MYSQL_HOST="$db" -e REBUILD_PROJECTS=false \
    tarscloud/tarsdemo:latest
client=/root/autotest/PythonTestCase/Projects/ProjectBase.py
docker cp "$network-node:$client" "$tmp/ProjectBase.py"
python3 - "$tmp/ProjectBase.py" <<'PY'
import pathlib
import sys

path = pathlib.Path(sys.argv[1])
source = path.read_text()
call = "requests.get(test_case.format(self._node_http_url))"
if source.count(call) != 1:
    raise SystemExit("Unexpected TarsDemo ping implementation, check the test image")
source = source.replace(call, "_ping_get(test_case.format(self._node_http_url))")
source += """

def _ping_get(url):
    import time
    from requests.adapters import HTTPAdapter
    from urllib3.util.retry import Retry
    # Activation can precede discovery. Allow an empty endpoint cache to
    # refresh (10s) before the Node.js proxy starts its 5s RPC deadline.
    if url.endswith("/test/pingJs"):
        time.sleep(15)
    # Eight connect retries with exponential backoff (up to 50.8s total sleep).
    retry = Retry(total=8, connect=8, read=0, status=0, backoff_factor=0.2,
                  respect_retry_after_header=False)
    with requests.Session() as session:
        session.mount("http://", HTTPAdapter(max_retries=retry))
        return session.get(url, timeout=(3, 30))
"""
compile(source, str(path), "exec")
path.write_text(source)
PY
docker cp "$tmp/ProjectBase.py" "$network-node:$client"
timeout --kill-after=15s 10m docker start -a "$network-node"
