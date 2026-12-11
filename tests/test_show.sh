#!/usr/bin/env bash
set -uo pipefail

ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

cat > "$TMP/model-link.toml" <<EOF
cache_root = "$TMP/cache"
link_name = "current"
require_marker = ".complete"
EOF

export MODEL_LINK_CONFIG="$TMP/model-link.toml"
out=$(bash "$ROOT/bin/model-link" show)

case $out in
  *"cache_root $TMP/cache"*) printf 'ok - show prints cache root\n' ;;
  *) printf 'not ok - show prints cache root\n'; exit 1 ;;
esac

case $out in
  *"target $TMP/cache/current"*) printf 'ok - show prints target\n' ;;
  *) printf 'not ok - show prints target\n'; exit 1 ;;
esac

bash "$ROOT/bin/model-link" -c "$TMP/missing.toml" show >/dev/null 2>&1
status=$?
if [ "$status" -eq 2 ]; then
  printf 'ok - missing config exits 2\n'
else
  printf 'not ok - missing config exits 2 (got %s)\n' "$status"
  exit 1
fi
