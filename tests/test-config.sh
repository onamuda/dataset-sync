#!/usr/bin/env bash
# Focused checks for the YAML reader in lib/config.sh.
set -uo pipefail

ROOT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
# shellcheck source=../lib/config.sh
. "$ROOT_DIR/lib/config.sh"

FAIL=0

fail() {
  printf 'not ok - %s (want %s, got %s)\n' "$1" "$2" "$3"
  FAIL=$((FAIL + 1))
}

expect() {
  if [ "$2" != "$3" ]; then
    fail "$1" "$2" "$3"
  fi
}

tmp=$(mktemp)
trap 'rm -f "$tmp"' EXIT

cat > "$tmp" <<'YAML'
remote: "/srv/datasets"
algorithm: sha256
sources:
  - data/raw
  - data/processed
YAML

expect "remote is unquoted" "/srv/datasets" "$(cfg_get "$tmp" remote)"
expect "existing key wins" "sha256" "$(cfg_get "$tmp" algorithm md5)"
expect "missing key uses default" "fallback" "$(cfg_get "$tmp" absent fallback)"
expect "two sources listed" "2" "$(cfg_list "$tmp" sources | wc -l | tr -d ' ')"
expect "first source" "data/raw" "$(cfg_list "$tmp" sources | head -n 1)"
expect "key presence true" "yes" "$(cfg_has "$tmp" remote && echo yes || echo no)"
expect "key presence false" "no" "$(cfg_has "$tmp" manifest && echo yes || echo no)"

if [ "$FAIL" -ne 0 ]; then
  printf '%s config checks failed\n' "$FAIL" >&2
  exit 1
fi
printf 'all config checks passed\n'
