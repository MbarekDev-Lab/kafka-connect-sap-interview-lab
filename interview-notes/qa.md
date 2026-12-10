# Interview notes: Kafka Connect and SAP

## Connector says `RUNNING`, but a task is `FAILED`. What does that mean?

Connector state describes the connector instance; tasks perform the data movement. A connector can remain `RUNNING` while one task has failed, so check both `/connectors/{name}/status` and each task state. Read the task trace, fix the root cause, and restart only when appropriate (`/connectors/{name}/tasks/{id}/restart`). Alert on failed tasks and stalled throughput, not only connector status.

## What causes `Unknown magic byte`?

Usually the consumer's deserializer does not match the bytes written to Kafka—for example, an Avro deserializer reads JSON or plain text. Confirm the producer's converter, topic data, and consumer deserializer agree; for Avro, also check Schema Registry connectivity and subject/schema compatibility. A Connect converter error occurs before downstream SMTs and should not be "fixed" by blindly changing the schema.

## How do schema mismatches differ from a bad payload?

A schema mismatch can mean an incompatible schema evolution, a writer/reader schema mismatch, the wrong converter, or records that do not conform to the declared schema. Check the actual topic serialization, registry subject/version, compatibility policy, and connector converter settings. Keep SAP source structures and canonical event contracts distinct when their evolution and ownership differ.

## Is Kafka Connect at-least-once or exactly-once?

The safe baseline is **at-least-once**: after a crash or uncertain commit, a source record or sink side effect may be repeated. Make SAP extraction checkpoints and target writes idempotent where possible, using stable business/event keys and deduplication. Some Kafka Connect paths and connector implementations support source exactly-once semantics with specific worker/broker/connector requirements; it is not an end-to-end guarantee for arbitrary SAP calls or external side effects. State the boundary and verify support for the exact connector and version.

## Why does a rebalance happen, and what should I expect?

Workers join/leave, tasks or configs change, or a worker becomes unhealthy; the group reassigns connector tasks. During reassignment, work may pause and in-flight work may be retried. More tasks than useful source partitions/API capacity do not create useful parallelism. Size task counts against SAP limits, partitioning, target throughput, and connector-specific constraints; monitor rebalance frequency and task startup failures.

## How would you choose an SAP integration pattern?

- **IDoc/batch**: preserve control record and message identity; make ingestion replayable and define duplicate handling. Batch arrival may be near-real-time, not transaction-time streaming.
- **RFC/BAPI/API**: manage credentials, rate limits, pagination, retries, SAP load, idempotency, and business-level error responses. Avoid an unbounded poller or assuming a successful transport call means a successful business transaction.
- **ODP/extractor**: design initial load and delta as a coordinated process with a durable checkpoint and reconciliation.
- **Events**: prefer supported event publication for low latency when available. Set keying/ordering, schema governance, and replay expectations deliberately.
- **CDC**: use an approved connector and extraction model; understand source load, transaction-log retention, snapshots, licensing, and SAP table semantics before choosing it.

Keep SAP-specific protocol handling at the boundary, publish well-owned events, and treat Connect as the runtime for supported connector plugins—not as an SAP protocol implementation. Protect credentials, minimize/mask personal data, and assign an owner for DLQ triage and replay.
