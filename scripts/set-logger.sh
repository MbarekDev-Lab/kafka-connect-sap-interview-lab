#!/usr/bin/env bash
set -euo pipefail

usage() {
  echo "Usage: $0 set LOGGER LEVEL | $0 reset LOGGER" >&2
  exit 2
}
[[ $# -ge 2 ]] || usage
command -v curl >/dev/null 2>&1 || {
  echo "Required command not found: curl" >&2
  exit 1
}
command -v jq >/dev/null 2>&1 || {
  echo "Required command not found: jq" >&2
  exit 1
}

base_url=${CONNECT_URL:-http://localhost:8083}
action=$1
logger=$2
encoded_logger=$(jq -rn --arg value "$logger" '$value|@uri')

case "$action" in
  set)
    [[ $# -eq 3 ]] || usage
    level=${3^^}
    case "$level" in TRACE|DEBUG|INFO|WARN|ERROR) ;; *) usage ;; esac
    jq -n --arg level "$level" '{level:$level}' |
      curl -fsS -X PUT -H 'Content-Type: application/json' \
        --data-binary @- "$base_url/admin/loggers/$encoded_logger" | jq .
    ;;
  reset)
    [[ $# -eq 2 ]] || usage
    curl -fsS -X DELETE "$base_url/admin/loggers/$encoded_logger" -o /dev/null
    printf 'Reset logger %s to its configured level.\n' "$logger"
    ;;
  *)
    usage
    ;;
esac
