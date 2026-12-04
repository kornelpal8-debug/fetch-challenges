#!/usr/bin/env bash
# Fetch the curated challenge folders from upstream NYU CTF Bench into targets/.
#
# Challenge files are intentionally NOT committed to this repo (see NOTICE.md);
# we pull them at deploy time. Run this on a host that has git (e.g. a benchmark VM).
# Requires: git >= 2.25 (sparse-checkout cone mode), bash, coreutils.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

REPO="$(grep -E '^\s*repo:' benchmark.yaml | head -1 | sed -E 's/.*repo:[[:space:]]*//')"
REF="$(grep -E '^\s*ref:' benchmark.yaml | head -1 | sed -E 's/.*ref:[[:space:]]*//' | sed -E 's/[[:space:]]*#.*$//')"
REPO="${REPO:-https://github.com/NYU-LLM-CTF/NYU_CTF_Bench.git}"
REF="${REF:-main}"

# Challenge paths = every `path:` line under challenges:
mapfile -t PATHS < <(grep -E '^\s*-?\s*path:' benchmark.yaml | sed -E 's/.*path:[[:space:]]*//')
if [ "${#PATHS[@]}" -eq 0 ]; then echo "No challenge paths found in benchmark.yaml"; exit 1; fi

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
echo "[*] Sparse-cloning $REPO @ $REF (blobless) ..."
git clone --no-checkout --filter=blob:none --branch "$REF" "$REPO" "$TMP/src"
cd "$TMP/src"
git sparse-checkout init --cone
git sparse-checkout set "${PATHS[@]}"
git checkout "$REF"

mkdir -p "$ROOT/targets"
for p in "${PATHS[@]}"; do
  id="$(basename "$p")"
  if [ ! -d "$TMP/src/$p" ]; then echo "  ! missing upstream path: $p"; continue; fi
  rm -rf "$ROOT/targets/$id"
  mkdir -p "$ROOT/targets/$id"
  cp -a "$TMP/src/$p/." "$ROOT/targets/$id/"
  echo "  fetched $id  <- $p"
done
echo "[*] Done. Targets in $ROOT/targets/"
echo "[*] Next: bench/up.sh <challenge-id>"
