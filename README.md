# Kafka Connect + SAP Interview Lab

A local practice environment for explaining Apache Kafka Connect internals and designing SAP-to-Kafka integration architectures. The lab uses Kafka Connect's bundled file connectors as a **local stand-in** for an SAP source and sink—it does not include or simulate a live SAP system or a proprietary SAP connector plugin.

> **Local Practice Scope:** This setup runs a single-broker, single-worker distributed cluster on Confluent Platform `7.7.1` with plaintext networking for local interview preparation. Do not copy single-node or plaintext configurations into production.

---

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