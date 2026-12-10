#!/usr/bin/env bash
set -euo pipefail

if [[ $# -gt 2 ]]; then
  echo "Usage: $0 [CONNECTOR [TASK_ID]]" >&2
  exit 2
fi
command -v curl >/dev/null 2>&1 || {
  echo "Required command not found: curl" >&2
  exit 1
}
command -v jq >/dev/null 2>&1 || {
  echo "Required command not found: jq" >&2
  exit 1
}

base_url=${CONNECT_URL:-http://localhost:8083}
if [[ $# -eq 2 ]]; then
  curl -fsS "$base_url/connectors/$1/tasks/$2/status" | jq .
elif [[ $# -eq 1 ]]; then
  curl -fsS "$base_url/connectors/$1/status" | jq .
else
  connectors=$(curl -fsS "$base_url/connectors" | jq -r '.[]')
  if [[ -z "$connectors" ]]; then
    echo "No connectors are registered."
    exit 0
  fi
  while IFS= read -r connector; do
    [[ -n "$connector" ]] || continue
    printf '\n== %s ==\n' "$connector"
    curl -fsS "$base_url/connectors/$connector/status" | jq .
  done <<< "$connectors"
fi
