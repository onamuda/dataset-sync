#!/usr/bin/env bash
# shellcheck shell=bash
# Manifest helpers used by bin/data-sync. Sourced, never executed directly.

manifest_write() {
  local root=$1 out=$2 algorithm=${3:-sha256}
  local base tmp
  base=$(basename -- "$out")
  tmp=$(mktemp "${out}.XXXXXX")

  (
    cd "$root" || exit 1
    find . -type f \
      ! -path './.git/*' \
      ! -name "$base" \
      ! -name "$base.*" \
      -print0 | sort -z | xargs -0 -r "${algorithm}sum"
  ) > "$tmp"

  mv -- "$tmp" "$out"
  printf 'manifest written: %s (%s entries)\n' "$out" "$(wc -l < "$out" | tr -d ' ')"
}

manifest_verify() {
  local root=$1 file=$2 algorithm=${3:-sha256}
  local output status

  if [ ! -f "$file" ]; then
    printf 'manifest not found: %s\n' "$file" >&2
    return 2
  fi

  output=$(cd "$root" && "${algorithm}sum" --check --quiet "$file" 2>&1) && status=0 || status=$?
  if [ "$status" -eq 0 ]; then
    printf 'manifest ok: %s\n' "$file"
    return 0
  fi

  printf 'manifest mismatch: %s\n' "$file" >&2
  printf '%s\n' "$output" >&2
  return 1
}

manifest_count() {
  local file=$1
  if [ ! -f "$file" ]; then
    printf '0\n'
    return 0
  fi
  wc -l < "$file" | tr -d ' '
}
