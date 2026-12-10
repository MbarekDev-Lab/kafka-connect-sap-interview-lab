#!/usr/bin/env bash
set -euo pipefail

usage() {
  echo "Usage: $0 [--validate] CONNECTOR_JSON" >&2
  exit 2
}

validate_only=false
if [[ "${1:-}" == "--validate" ]]; then
  validate_only=true
  shift
fi
[[ $# -eq 1 && -f "$1" ]] || usage

for command in curl jq; do
  command -v "$command" >/dev/null 2>&1 || {
    echo "Required command not found: $command" >&2
    exit 1
  }
done

file=$1
base_url=${CONNECT_URL:-http://localhost:8083}
name=$(jq -er '.name | strings | select(length > 0)' "$file")
config=$(jq -ce '.config | objects' "$file")
connector_class=$(jq -er '.config["connector.class"] | strings | select(length > 0)' "$file")

request() {
  local method=$1 url=$2 payload=$3 response status body
  response=$(curl -sS -X "$method" -H 'Content-Type: application/json' \
    --data "$payload" -w $'\n%{http_code}' "$url") || {
    echo "Could not reach Kafka Connect REST API at $base_url" >&2
    return 1
  }
  status=${response##*$'\n'}
  body=${response%$'\n'*}
  if [[ ! "$status" =~ ^2[0-9][0-9]$ ]]; then
    printf 'Kafka Connect returned HTTP %s:\n%s\n' "$status" "$body" >&2
    return 1
  fi
  printf '%s\n' "$body"
}

if [[ "$validate_only" == true ]]; then
  encoded_class=$(jq -rn --arg value "$connector_class" '$value|@uri')
  result=$(request POST "$base_url/connector-plugins/$encoded_class/config/validate" "$config")
  printf '%s\n' "$result" | jq .
  error_count=$(printf '%s\n' "$result" | jq -r '.errorCount // 0')
  if [[ "$error_count" -ne 0 ]]; then
    echo "Connector configuration has $error_count validation error(s)." >&2
    exit 1
  fi
  exit 0
fi

result=$(request PUT "$base_url/connectors/$name/config" "$config")
printf '%s\n' "$result" | jq .
