# Services and ports

The compose project is called `confluent-demo`. All containers share one network and reach each other by service name. The host ports below are fixed and can be changed in `.env`.

## Host ports

| Port | Service | Variable | Notes |
|---|---|---|---|
| 9092 | Kafka broker (host listener) | `PORT_BROKER` | clients on your laptop: `localhost:9092` |
| 8081 | Schema Registry | `PORT_SCHEMA_REGISTRY` | |
| 8083 | Kafka Connect REST | `PORT_CONNECT` | |
| 9021 | Control Center | `PORT_C3` | |
| 9090 | Prometheus (Control Center metrics) | `PORT_PROMETHEUS` | |
| 9093 | Alertmanager | `PORT_ALERTMANAGER` | |
| 5432 | PostgreSQL | `PORT_POSTGRES` | a local PostgreSQL on 5432 is the most common conflict |
| 8087 | Insurance generator | `PORT_DATAGEN` | |
| 8080 | Kafbat UI | `PORT_KAFKA_UI` | read-only topics, messages, schemas, Connect |
| 8082 | Flink web UI and REST | `PORT_FLINK` | profile `flink`; 8082 on the host, 8081 inside |
| 1521 | Oracle Database Free (`FREEPDB1`) | `PORT_ORACLE` | profile `oracle`; see [Oracle (optional)](oracle.md) |

Before the first start check that they are free:

```bash
lsof -iTCP -sTCP:LISTEN -P | grep -E ':(8080|9092|8081|8083|9021|9090|9093|5432|8087|8082|1521)\b'
```

If one is taken, set another value in `.env` (for example `PORT_POSTGRES=15432`). Containers keep using the internal ports, so only your own clients change.

## Containers

| Service | Role | Depends on | Memory setting |
|---|---|---|---|
| `broker` | one node with `broker,controller` roles (KRaft), listeners `broker:29092` (containers) and `localhost:9092` (host) | | `BROKER_HEAP` (1g) |
| `schema-registry` | Avro schemas, subjects `<topic>-key` and `<topic>-value` | broker | `SCHEMA_REGISTRY_HEAP` (256m) |
| `connect` | Connect worker with Debezium and Datagen plugins | broker, Schema Registry | `CONNECT_HEAP` (1g) |
| `c3-config-init` | one-shot, copies the Prometheus and Alertmanager files into a volume | | |
| `prometheus`, `alertmanager` | metrics store and alerting that Control Center next gen uses | | |
| `kafka-ui` | Kafbat UI, read only, configured for the broker, Schema Registry and Connect | broker, Schema Registry, Connect | `-Xmx384m` |
| `control-center` | web UI | broker, Schema Registry, Connect | |
| `postgres` | `wal_level=logical`, volume `pg-data` | | |
| `datagen-init` | one-shot `init-db`: roles `datagen` and `debezium`, database `insurance`, tables, publication `dbz_insurance` | postgres | |
| `datagen` | the generator UI and API | datagen-init, broker, Schema Registry | |
| `datagen-stream` | profile `stream`: new customers and updates every 10 s | datagen-init | |
| `flink-jobmanager`, `flink-taskmanager` | profile `flink`; checkpoints in the shared volume `flink-checkpoints` | | 1 GiB and 2 GiB process size |
| `oracle` | profile `oracle`: Oracle Database Free, ARCHIVELOG, supplemental logging, users `CDC` and `CDCDEMO` (`oracle/init/`), volume `oracle-data` | | about 2 to 3 GiB |

## Profiles

| Command | Starts |
|---|---|
| `docker compose up -d` | everything except Flink and the stream loop |
| `docker compose --profile flink up -d` | plus Flink |
| `docker compose --profile stream up -d` | plus a continuous generator loop |
| `ORACLE_ENABLED=true docker compose --profile oracle up -d` | plus Oracle, and the generator writes to it |

`bin/demo up --profile flink` does the same as the second line. `bin/demo up --profile oracle` sets `ORACLE_ENABLED=true` for you.

## Versions and tags

All tags can be changed in `.env`. Every tag below was checked against Docker Hub on 2026-12-15.

| Component | Tag | Note |
|---|---|---|
| `confluentinc/cp-server`, `cp-schema-registry`, `cp-server-connect` | 8.4.1 | same as the OpenShift variant |
| `confluentinc/cp-enterprise-control-center-next-gen`, `-prometheus`, `-alertmanager` | 2.7.1 | same |
| Debezium PostgreSQL connector | 3.2.6-4 | from Confluent Hub, at image build time |
| Datagen connector | 0.7.4 | from Confluent Hub, at image build time |
| `postgres` | 18 | OpenShift variant: `quay.io/sclorg/postgresql-18-c9s` |
| Apache Flink | 2.3.1 (`flink:2.3.1-scala_2.12-java17`) | the Kafka connector jar `5.1.0-2.3` and `flink-sql-avro-confluent-registry` 2.3.1 are added from Maven Central |
| `ghcr.io/kafbat/kafka-ui` | v1.5.1 | latest release, amd64 and arm64 |
| `aseelert/insurance-data-generator` | 2.0.2 | amd64 and arm64 |
| `container-registry.oracle.com/database/free` | 23.26.3.0 | Oracle AI Database 26ai Free (release 23.26.3), amd64 and arm64, profile `oracle` |
