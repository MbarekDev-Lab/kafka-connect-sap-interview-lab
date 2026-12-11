#!/usr/bin/env bash
set -euo pipefail

base_url=${CONNECT_URL:-http://localhost:8083}
echo "Waiting for Kafka Connect at $base_url..."
while [[ $(curl -s -o /dev/null -w '%{http_code}' "$base_url/connectors") -ne 200 ]]; do
  echo "$(date) - Kafka Connect is not ready; retrying..."
  sleep 5
done
echo "Kafka Connect is ready."
