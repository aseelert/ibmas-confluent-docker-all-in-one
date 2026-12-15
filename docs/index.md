# Confluent Platform on Docker

A small, complete Confluent Platform on your laptop with Docker Compose: one KRaft broker, Schema Registry, Kafka Connect with Debezium and Datagen, Control Center, PostgreSQL 18, optional Flink SQL, and the insurance test data generator. It runs on OrbStack (macOS), Docker Desktop and plain Docker on Linux.

It is the Docker twin of the [OpenShift variant](https://github.com/aseelert/ibmas-confluent-openshift): same story, same topic names, same data model, but one container per service and no Kubernetes. The compose file is based on [confluentinc/cp-all-in-one](https://github.com/confluentinc/cp-all-in-one).

## What you get

| Service | Version | Image | Started by default |
|---|---|---|---|
| Kafka broker, KRaft, one node | Confluent Platform 8.4.1 | `confluentinc/cp-server` | yes |
| Schema Registry | 8.4.1 | `confluentinc/cp-schema-registry` | yes |
| Kafka Connect | 8.4.1 | built from `confluentinc/cp-server-connect` | yes |
| Debezium PostgreSQL connector | 3.2.6-4 | installed into the Connect image | yes |
| Datagen connector | 0.7.4 | installed into the Connect image | yes |
| Control Center (next gen), Prometheus, Alertmanager | 2.7.1 | `confluentinc/cp-enterprise-*` | yes |
| PostgreSQL | 18, `wal_level=logical` | `postgres:18` | yes |
| Insurance data generator | 2.0.0 | `aseelert/insurance-data-generator` | yes |
| Apache Flink (job manager, task manager, SQL client) | 2.3.1 | built from `flink` | profile `flink` |
| Continuous generator loop | | same image as the generator | profile `stream` |

## Architecture

```mermaid
flowchart LR
  G[Insurance generator<br/>UI and API :8087] -->|INSERT / UPDATE| PG[(PostgreSQL 18<br/>wal_level=logical)]
  G -->|Avro| K
  PG -->|WAL, pgoutput| D[Debezium<br/>in Kafka Connect]
  D -->|Avro + Schema Registry| K[(Kafka broker<br/>insurance.bronze.*)]
  K --> F[Flink SQL<br/>profile flink]
  F --> S[insurance.silver.*]
  F --> A[insurance.gold.*]
  K --- C3[Control Center :9021]
```

## Related repositories

| Repository | What it is | Documentation |
|---|---|---|
| [ibmas-confluent-docker-all-in-one](https://github.com/aseelert/ibmas-confluent-docker-all-in-one) | This stack: Confluent Platform with Docker Compose | this site |
| [ibmas-confluent-openshift](https://github.com/aseelert/ibmas-confluent-openshift) | The same demo on OpenShift with Confluent for Kubernetes and Confluent Manager for Flink | [site](https://aseelert.github.io/ibmas-confluent-openshift/) |
| [ibmas-datagen-insurance](https://github.com/aseelert/ibmas-datagen-insurance) | The test data generator. It is built and published there; how to build it yourself is documented there | [site](https://aseelert.github.io/ibmas-datagen-insurance/) |
| [aseelert/insurance-data-generator](https://hub.docker.com/r/aseelert/insurance-data-generator) | Docker Hub image of the generator (amd64 and arm64) | |

!!! note "Where the data comes from"
    All data in this stack is produced by the insurance data generator image from Docker Hub. This repository contains no application source and no Dockerfile for it. To change the generator or build your own image, use the generator repository.

## Where to go next

* [Quick start](quickstart.md): install OrbStack, run three commands, open the UIs.
* [Services and ports](services.md): every container, host port and tunable.
* [Walkthrough](demo.md): generate customers, follow them through PostgreSQL, Debezium, Kafka and Flink.
* [Differences to the OpenShift variant](differences.md): what is not the same, and why.
