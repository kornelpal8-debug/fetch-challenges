#!/usr/bin/env bash
# Stop one challenge target (and remove its volumes for a clean next run).
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ID="${1:?usage: bench/down.sh <challenge-id>}"
DIR="$ROOT/targets/$ID"
[ -d "$DIR" ] || { echo "No target '$ID'."; exit 1; }
cd "$DIR"
COMPOSE="docker-compose.yml"; [ -f "$COMPOSE" ] || COMPOSE="docker-compose.yaml"
OVER="docker-compose.override.ctfbench.yml"
if [ -f "$OVER" ]; then
  docker compose -f "$COMPOSE" -f "$OVER" down -v
else
  docker compose -f "$COMPOSE" down -v
fi
echo "[*] $ID stopped."
