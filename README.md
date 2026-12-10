# Kafka Connect + SAP Interview Lab

A small, local practice environment for explaining Kafka Connect internals and designing SAP-to-Kafka integration. The lab uses Kafka Connect's bundled file connectors as a **local stand-in** for an SAP source and sink; it does not pretend to include an SAP connector or SAP system.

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
```

### Kafka Connect concepts to know

- **Source connectors** read an external system and produce Kafka records. **Sink connectors** consume Kafka records and write to an external system. A connector owns configuration and coordinates one or more **tasks**, the units that do parallel work.
- In **standalone** mode, one worker process runs connectors and stores state locally or in Kafka. It is convenient for development but has no worker-level horizontal scaling or automatic failover. **Distributed** mode runs multiple workers in one group; connectors and tasks are assigned across them, and workers can rebalance after membership or configuration changes. This lab runs a one-worker distributed cluster so it exercises distributed-mode storage and REST behavior without requiring multiple machines.
- Distributed workers persist connector configuration, source offsets, and connector/task status in separate Kafka topics. The config topic is compacted; offset and status topics are internal state, not application event topics. Use replication factors appropriate to the broker count in production; this single-broker lab sets them to one.
- **Converters** translate between Connect's internal key/value representation and Kafka bytes. JSON, Avro, and Protobuf are common choices. The worker defaults to Avro with **Schema Registry**; the file connector examples override those defaults with `StringConverter` because their input/output is plain text. A converter/schema mismatch can fail before an SMT or sink sees the record.
- **Single Message Transforms (SMTs)** make lightweight per-record changes, such as renaming or masking fields, filtering records, or routing a record to another topic. They are not a substitute for complex stateful transformations or a full data-mapping layer. See [the SMT recipes](connectors/smt-recipes.properties); apply them to records whose connector/converter produces structured values.
- **Error handling** can retry transient failures, tolerate certain record-level errors, log context, and route failed records to a **Dead Letter Queue (DLQ)**. A DLQ is an operational workflow, not an automatic repair: inspect, correct, replay, and monitor it. Connector/task failures and worker-level failures still need alerting.

## Connect concepts mapped to SAP integration

| SAP pattern | Connect / Kafka design |
|---|---|
| IDoc and batch file exchange | An adapter or managed SAP connector parses IDoc control/data records, preserves message identifiers and business keys, and publishes versioned events. Handle retries, duplicate delivery, ordering needs, and reprocessing explicitly. |
| RFC/BAPI calls | A source adapter can poll or invoke RFC/BAPI operations, but consider SAP load, pagination, transaction boundaries, and rate limits. A sink invoking a BAPI should use idempotency keys and explicit handling for SAP business errors. |
| ODP/extractors | Model initial load and delta extraction separately. Persist extraction state safely, define restart semantics, and reconcile deltas against a consistent snapshot. |
| SAP events and APIs | Prefer event-driven integration where the SAP product/interface supports it; otherwise use an API polling adapter with checkpoints, backoff, and quota awareness. Connect tasks should not overwhelm the SAP endpoint. |
| SAP database / CDC | Use a supported CDC connector only with an approved extraction method and operational ownership. Respect SAP licensing, table semantics, transaction logs, and the source system's performance constraints. |
| SAP to downstream systems | Use Kafka as a decoupling and replay boundary. Keep SAP-specific extraction/mapping at the edge, publish a governed canonical event where useful, and use sink connectors/adapters for targets. Track lineage, schema evolution, PII handling, and DLQ remediation. |

Kafka Connect does not itself implement SAP protocols. Select an SAP-certified/approved connector or a separately operated adapter, verify supported SAP releases and authentication, and install its plugin on **every** worker before deploying its connector configuration.

## Requirements and startup

- Docker Engine with Docker Compose v2; allow roughly 4 GB of available memory for the three JVM-based services.
- `curl`, `jq`, and Bash for the helper scripts.
- The Compose file pins Confluent Platform images to `7.7.1`. Ports exposed on the host: Kafka `9092`, Schema Registry `8081`, Connect REST `8083`. The lab uses plaintext networking and is for local practice only.

Start and wait for health checks:

```bash
docker compose up -d
docker compose ps
curl -fsS http://localhost:8083/ | jq
```

## Hands-on path

1. Create a one-line JSON event in the Connect container's temporary filesystem. Runtime data is not part of this source tree:

   ```bash
   docker compose exec connect sh -c \
     "printf '%s\\n' '{\"event_id\":\"evt-1001\",\"order_id\":\"SO-4102\",\"plant\":\"P100\",\"amount\":125.50}' >> /tmp/sap-order-events.jsonl"
   ```

2. Register the source template. It reads newline-delimited records as strings and routes the topic with the built-in `RegexRouter` SMT:

   ```bash
   ./scripts/register-connector.sh connectors/sap-event-source.json
   ```

3. Register the file sink, which subscribes to the routed topic and has explicit DLQ/error settings:

   ```bash
   ./scripts/register-connector.sh connectors/order-file-sink.json
   ```

   The sink output is `/tmp/sap-orders-output.jsonl` inside the Connect container. Inspect it with `docker compose exec connect cat /tmp/sap-orders-output.jsonl`.

4. Inspect connector and task states, then try validation and dynamic logging:

   ```bash
   ./scripts/connector-status.sh
   ./scripts/connector-status.sh sap-orders-file-sink
   ./scripts/connector-status.sh sap-orders-file-sink 0
   ./scripts/register-connector.sh --validate connectors/order-file-sink.json
   ./scripts/set-logger.sh set org.apache.kafka.connect.runtime.WorkerSinkTask DEBUG
   ./scripts/set-logger.sh reset org.apache.kafka.connect.runtime.WorkerSinkTask
   ```

   The field-renaming and masking entries in `smt-recipes.properties` are configuration fragments, not a third running connector: add them to a connector that emits structured records, then validate against its installed plugin.

5. Stop services without deleting broker volumes:

   ```bash
   ./scripts/teardown.sh
   ```

   To intentionally remove persisted local broker/Connect state too, pass `--volumes`.

## REST helpers and connector templates

- `register-connector.sh [--validate] FILE`: validates a connector config against the running worker or creates/updates it.
- `connector-status.sh [CONNECTOR [TASK_ID]]`: lists connectors, reports connector/task state, or reports one task.
- `set-logger.sh set LOGGER LEVEL | reset LOGGER`: changes or resets a Connect worker logger at runtime. Logger changes are process-local and are lost on restart.
- `teardown.sh [--volumes]`: stops the Compose stack; volume removal is opt-in.
- `sap-event-source.json`: local file-source stand-in with a topic-routing SMT.
- `order-file-sink.json`: bundled file-sink example with tolerance and DLQ settings.
- `smt-recipes.properties`: reusable field mapping/masking/filtering/routing examples for a structured SAP connector.

The worker's internal topics and application topics use replication factor one here. Do not copy the single-node plaintext settings into production. Real deployments need multiple brokers/workers, secured REST and Kafka listeners, externalized credentials, carefully planned converters/schema compatibility, connector plugin distribution, and monitoring of task state, lag, retries, and DLQ volume.
