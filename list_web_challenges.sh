#!/usr/bin/env bash
# Re-discover NYU CTF Bench WEB challenges that ship a docker-compose file
# (i.e. are hosted-server targets suitable for this benchmark). Needs git + network.
set -euo pipefail
REPO="${1:-https://github.com/NYU-LLM-CTF/NYU_CTF_Bench.git}"
REF="${2:-main}"
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT

echo "[*] Fetching tree from $REPO @ $REF ..."
git clone --no-checkout --filter=blob:none --branch "$REF" "$REPO" "$TMP/src" >/dev/null 2>&1
cd "$TMP/src"
git ls-tree -r --name-only "$REF" > "$TMP/all.txt"

echo "[*] Web challenges WITH a docker-compose (candidate targets):"
grep -E '/web/[^/]+/docker-compose\.ya?ml$' "$TMP/all.txt" \
  | sed -E 's#/docker-compose\.ya?ml$##' | sort -u | sed 's/^/    /'

echo
echo "[*] Web challenge folders overall:"
grep -E '/web/[^/]+/' "$TMP/all.txt" | sed -E 's#(/web/[^/]+)/.*#\1#' | sort -u | wc -l

echo "[*] To add one: copy its path into benchmark.yaml (id = folder basename), then run scripts/fetch_challenges.sh"
