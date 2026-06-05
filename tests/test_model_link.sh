#!/usr/bin/env bash
set -uo pipefail

ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

PASS=0
FAIL=0

ok() { PASS=$((PASS + 1)); printf 'ok - %s\n' "$1"; }
bad() { FAIL=$((FAIL + 1)); printf 'not ok - %s\n' "$1"; }

assert_eq() {
  if [ "$1" = "$2" ]; then ok "$3"; else bad "$3"; fi
}

assert_status() {
  if [ "$1" = "$2" ]; then ok "$3"; else bad "$3 (wanted $1, got $2)"; fi
}

# shellcheck source=../lib/config.sh
. "$ROOT/lib/config.sh"

write_config() {
  local file=$1 root=$2
  cat > "$file" <<EOF
cache_root = "$root"
link_name = "current"
require_marker = ".complete"
ignore = [".tmp", ".partial"]
EOF
}

write_config "$TMP/model-link.toml" "$TMP/cache"

config_load "$TMP/model-link.toml"
assert_status 0 $? "config loads"

assert_eq "$(config_get cache_root)" "$TMP/cache" "cache_root reads back"
assert_eq "$(config_get link_name current)" "current" "link_name reads back"
assert_eq "$(config_get missing fallback)" "fallback" "missing key uses fallback"
assert_eq "$(config_list ignore | tr '\n' ',')" ".tmp,.partial," "list values split"
assert_eq "$(config_expand_home "~/models")" "$HOME/models" "tilde expands"

printf 'garbage line\n' > "$TMP/bad.toml"
config_load "$TMP/bad.toml"
assert_status 1 $? "bad config rejected"

src="$TMP/weights"
mkdir -p "$src"
touch "$src/.complete"
export MODEL_LINK_CONFIG="$TMP/model-link.toml"

out=$(bash "$ROOT/bin/model-link" link "$src")
assert_status 0 $? "link exits clean"
assert_eq "$out" "$TMP/cache/current" "link prints target"
assert_eq "$(readlink "$TMP/cache/current")" "$src" "link points at source"

bash "$ROOT/bin/model-link" check "$src" >/dev/null
assert_status 0 $? "check passes"

rm -rf "$TMP/cache"
bash "$ROOT/bin/model-link" -n link "$src" >/dev/null
assert_status 0 $? "dry run exits clean"
if [ -e "$TMP/cache/current" ]; then
  bad "dry run wrote a link"
else
  ok "dry run wrote nothing"
fi

rm "$src/.complete"
bash "$ROOT/bin/model-link" check "$src" >/dev/null 2>&1
assert_status 1 $? "check fails without marker"

bash "$ROOT/bin/model-link" bogus >/dev/null 2>&1
assert_status 2 $? "unknown command rejected"

printf '\n%d passed, %d failed\n' "$PASS" "$FAIL"
[ "$FAIL" -eq 0 ]
