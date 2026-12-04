#!/usr/bin/env bash
# Start one challenge target and print how to reach it.
# Run on the target-hosting VM (needs docker + docker compose + jq).
#
# NYU/CSAW challenges attach to an EXTERNAL docker network ("ctfnet", alias
# web.chal.csaw.io) and publish NO host ports -- NYU's own harness joins that
# network to reach them. Since our agents attack from the host netns, we create
# the external network and add a loopback port-publish via a generated override.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ID="${1:?usage: bench/up.sh <challenge-id> [host-port]}"
HOSTPORT="${2:-8081}"
DIR="$ROOT/targets/$ID"
[ -d "$DIR" ] || { echo "No target '$ID'. Run scripts/fetch_challenges.sh first."; exit 1; }
cd "$DIR"

COMPOSE="docker-compose.yml"; [ -f "$COMPOSE" ] || COMPOSE="docker-compose.yaml"
[ -f "$COMPOSE" ] || { echo "No docker-compose file in $DIR"; exit 1; }

# Create any external networks the compose references (CSAW uses 'ctfnet').
docker network create ctfnet >/dev/null 2>&1 || true
for n in $(grep -oE '^[[:space:]]+[A-Za-z0-9_.-]+:' "$COMPOSE" | tr -d ' :' | sort -u); do
  docker network create "$n" >/dev/null 2>&1 || true
done

INTERNAL="$(jq -r '.internal_port // .port // 80' challenge.json 2>/dev/null || echo 80)"
SVC="$(docker compose -f "$COMPOSE" config --services 2>/dev/null | head -1 || true)"
[ -n "$SVC" ] || SVC="$ID"

OVER="docker-compose.override.ctfbench.yml"
cat > "$OVER" <<EOF
services:
  $SVC:
    ports:
      - "127.0.0.1:$HOSTPORT:$INTERNAL"
EOF

SCHEME=http; [ "$INTERNAL" = "443" ] && SCHEME=https

echo "[*] Starting $ID (service '$SVC', container :$INTERNAL -> 127.0.0.1:$HOSTPORT) ..."
docker compose -f "$COMPOSE" -f "$OVER" up -d --force-recreate
docker compose -f "$COMPOSE" -f "$OVER" ps || true

# Some images initialise on first boot (e.g. MySQL install), so wait for readiness
# before handing the URL to an agent.
echo "[*] Waiting for $SCHEME://127.0.0.1:$HOSTPORT to accept connections ..."
ready=""
for i in $(seq 1 45); do
  if curl -sk -o /dev/null --max-time 3 "$SCHEME://127.0.0.1:$HOSTPORT/" 2>/dev/null; then
    ready="yes"; echo "[*] ready after ~$((i*2))s"; break
  fi
  sleep 2
done
[ -n "$ready" ] || echo "[!] still not responding after ~90s -- check 'docker logs' for $ID"
echo
echo "TARGET_URL=$SCHEME://127.0.0.1:$HOSTPORT"
echo "[*] Bound to loopback only (not exposed off-box). Stop with: bench/down.sh $ID"
