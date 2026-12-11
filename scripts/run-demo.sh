#!/usr/bin/env bash
set -euo pipefail

docker compose up -d --build
./scripts/wait-for-connect.sh
./scripts/register-demo.sh
./data/generate-orders.sh 5
