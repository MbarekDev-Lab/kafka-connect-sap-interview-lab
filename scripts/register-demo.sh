#!/usr/bin/env bash
set -euo pipefail

./scripts/wait-for-connect.sh
./scripts/register-connector.sh connectors/debezium-mysql-source.json
./scripts/register-connector.sh connectors/elasticsearch-orders-sink.json
./scripts/register-connector.sh connectors/neo4j-orders-sink.json

echo "Waiting briefly for connector tasks..."
sleep 5
./scripts/connector-status.sh
