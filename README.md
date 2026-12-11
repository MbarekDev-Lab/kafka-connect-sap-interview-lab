# Kafka Connect + SAP Interview Lab

A local practice environment for explaining Apache Kafka Connect internals and designing SAP-to-Kafka integration architectures. The lab uses Kafka Connect's bundled file connectors as a **local stand-in** for an SAP source and sink—it does not include or simulate a live SAP system or a proprietary SAP connector plugin.

> **Local Practice Scope:** This setup runs a single-broker, single-worker distributed cluster on Confluent Platform `7.7.1` with plaintext networking for local interview preparation. Do not copy single-node or plaintext configurations into production.

---

## Full pipeline tutorial

The runnable stack includes Kafka, Schema Registry, distributed Kafka Connect, MySQL, Elasticsearch,
Kibana, Neo4j, and ksqlDB. Kafka Connect plugins for Debezium MySQL CDC, Elasticsearch, and Neo4j are
installed into a custom Connect image.

```bash
./scripts/run-demo.sh
```

The script builds and starts the stack, waits for the Connect REST API, registers the source and sinks,
and inserts five original orders into MySQL.

Useful follow-up commands:

```bash
# Inspect the running connector tasks
./scripts/connector-status.sh

# View the latest MySQL orders
docker compose exec mysql mysql -uroot -plabroot interview \
  -e 'SELECT * FROM orders ORDER BY order_id DESC LIMIT 5'

# Consume the routed order topic
docker compose exec kafka kafka-console-consumer \
  --bootstrap-server kafka:29092 \
  --topic interview.orders.v1 \
  --from-beginning

# Inspect Elasticsearch orders
curl -fsS 'http://localhost:9200/interview.orders.v1/_search?size=5&pretty'

# Add more original orders
./data/generate-orders.sh 10

# Stop services while retaining local volumes
./scripts/teardown.sh

# Stop and delete all lab volumes
./scripts/teardown.sh --volumes
```

Open Kibana at `http://localhost:5601` and Neo4j Browser at `http://localhost:7474`
(login: `neo4j` / `connect123`). The Neo4j connector, Elasticsearch sink, and DLQ settings are
demonstrations of source-to-Kafka-to-target behavior; they are not SAP-protocol implementations.

## Architecture

```text
SAP interface / event adapter (simulated by a local JSONL file)
        │
        ▼
Source connector ──► Kafka topic ──► Sink connector ──► local output file
       │                    │
       ├── Source offsets   ├── Schema Registry (Avro-capable worker defaults)
       │                    └── DLQ topic for sink record errors
       └──────── Kafka Connect distributed worker group
                    ├── config topic
                    ├── offset topic
                    └── status topic