#!/usr/bin/env bash
set -euo pipefail

usage() {
  echo "Usage: $0 [--volumes]" >&2
  exit 2
}
[[ $# -le 1 ]] || usage

compose_args=(down)
if [[ $# -eq 1 ]]; then
  [[ "$1" == "--volumes" ]] || usage
  compose_args+=(--volumes)
fi

docker compose "${compose_args[@]}"
