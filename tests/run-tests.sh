#!/usr/bin/env bash
# Plain bash test runner: no framework, no dependencies.
set -uo pipefail

ROOT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
# shellcheck source=../lib/config.sh
. "$ROOT_DIR/lib/config.sh"
# shellcheck source=../lib/checksums.sh
. "$ROOT_DIR/lib/checksums.sh"

PASS=0
FAIL=0
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT

ok() { printf 'ok - %s\n' "$1"; PASS=$((PASS + 1)); }
no() { printf 'not ok - %s\n' "$1"; FAIL=$((FAIL + 1)); }

assert_eq() {
  local desc=$1 want=$2 got=$3
  if [ "$want" = "$got" ]; then
    ok "$desc"
  else
    no "$desc (want '$want', got '$got')"
  fi
}

test_reads_remote() {
  local got
  got=$(cfg_get "$ROOT_DIR/config/sync.yml" remote)
  assert_eq "remote comes from config" "/srv/datasets" "$got"
}

test_defaults() {
  local got
  got=$(cfg_get "$ROOT_DIR/config/sync.yml" algorithm md5)
  assert_eq "algorithm has a value" "sha256" "$got"
  got=$(cfg_get "$ROOT_DIR/config/sync.yml" absent fallback)
  assert_eq "missing key uses default" "fallback" "$got"
}

test_sources_list() {
  local got first
  got=$(cfg_list "$ROOT_DIR/config/sync.yml" sources | wc -l | tr -d ' ')
  assert_eq "two sources listed" "2" "$got"
  first=$(cfg_list "$ROOT_DIR/config/sync.yml" sources | head -n 1)
  assert_eq "first source is data/raw" "data/raw" "$first"
}

test_manifest_roundtrip() {
  local dir=$WORK/tree out=$WORK/tree/manifest.sha256
  mkdir -p "$dir/nested"
  printf 'alpha\n' > "$dir/a.txt"
  printf 'beta\n' > "$dir/nested/b.txt"
  manifest_write "$dir" "$out" sha256 >/dev/null
  assert_eq "manifest has two entries" "2" "$(manifest_count "$out")"
  manifest_verify "$dir" "$out" sha256 >/dev/null
  assert_eq "verify passes on clean tree" "0" "$?"
}

test_manifest_detects_drift() {
  local dir=$WORK/drift out=$WORK/drift/manifest.sha256 status
  mkdir -p "$dir"
  printf 'alpha\n' > "$dir/a.txt"
  manifest_write "$dir" "$out" sha256 >/dev/null
  printf 'changed\n' > "$dir/a.txt"
  manifest_verify "$dir" "$out" sha256 >/dev/null 2>&1
  status=$?
  assert_eq "verify fails after edit" "1" "$status"
}

test_cli_surface() {
  local status
  "$ROOT_DIR/bin/data-sync" --help >/dev/null 2>&1
  assert_eq "help exits zero" "0" "$?"
  "$ROOT_DIR/bin/data-sync" --nope >/dev/null 2>&1
  status=$?
  assert_eq "unknown flag exits two" "2" "$status"
}

test_reads_remote
test_defaults
test_sources_list
test_manifest_roundtrip
test_manifest_detects_drift
test_cli_surface

printf '\npassed: %s failed: %s\n' "$PASS" "$FAIL"
[ "$FAIL" -eq 0 ]
