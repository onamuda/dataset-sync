#!/usr/bin/env bash
# shellcheck shell=bash
# Small reader for the flat YAML in config/sync.yml.
# It understands "key: value" lines and "- item" list entries, nothing else.

cfg_get() {
  local file=$1 key=$2 default=${3-}
  local value
  value=$(grep -E "^${key}:" "$file" | head -n 1 | sed -e "s/^${key}:[[:space:]]*//" -e 's/[[:space:]]*$//')
  value=${value%\"}
  value=${value#\"}
  printf '%s' "${value:-$default}"
}

cfg_list() {
  local file=$1 key=$2
  awk -v key="$key" '
    $0 ~ "^" key ":" { inside = 1; next }
    inside && $0 !~ /^[[:space:]]/ { inside = 0 }
    inside && /^[[:space:]]*-[[:space:]]*/ {
      line = $0
      sub(/^[[:space:]]*-[[:space:]]*/, "", line)
      gsub(/^\"|\"$/, "", line)
      print line
    }
  ' "$file"
}

cfg_has() {
  local file=$1 key=$2
  grep -qE "^${key}:" "$file"
}
