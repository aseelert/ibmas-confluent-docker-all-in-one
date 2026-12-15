# Confluent Platform on Docker

This repository gives you a small Confluent Platform on your own computer. You start it with one command, and it runs as a handful of Docker containers. It contains Kafka (the message broker), a place to store data formats (Schema Registry), Kafka Connect with Debezium (which copies database changes into Kafka), and web pages to look at everything. A test data generator fills a PostgreSQL database with fake insurance customers, and the stack follows those customers through Kafka. Flink SQL is optional and cleans the data and builds summaries. Nothing here is meant for production; it is a place to learn and to demo.

You do not need to know Confluent or Docker well. The next pages take you from nothing to a running demo, step by step.

## The flow in one picture

```mermaid
flowchart LR
  classDef src fill:#e5e7eb,stroke:#6b7280,color:#111827
  classDef kafka fill:#d9a066,stroke:#8a5a2b,color:#1f1306
  classDef flink fill:#6047ff,stroke:#3b2bb3,color:#ffffff
  classDef res fill:#e6c14f,stroke:#9a7b12,color:#2a2005
  G[Data generator<br/>fake customers]:::src -->|rows| PG[(PostgreSQL)]:::src
  PG -->|Debezium copies changes| K[Kafka topics<br/>bronze]:::kafka
  G -->|direct send| K
  K -->|Flink SQL<br/>optional| S[Clean data<br/>silver]:::flink
  S --> GO[Summaries<br/>gold]:::res
```

Bronze means the data as it arrives, silver means checked and cleaned, gold means ready-made summaries. [Data lineage](lineage.md) explains this in detail.

## Your path through this site

1. [What you need](requirements.md): the computer and software to bring.
2. [Start in 5 steps](quickstart.md): get the demo running.
3. [Check that it works](verify.md): what to open and what you should see, with screenshots.
4. [Stop and clean up](cleanup.md).
5. [Troubleshooting](troubleshooting.md) if something goes wrong.

After that, the deeper pages: [services and ports](services.md), [walkthrough](demo.md), [data lineage](lineage.md), [data model](data-model.md), [operations](operations.md), [differences to the OpenShift variant](differences.md) and [credits](credits.md).

## Related repositories

| Repository | What it is | Documentation |
|---|---|---|
| [ibmas-confluent-docker-all-in-one](https://github.com/aseelert/ibmas-confluent-docker-all-in-one) | This stack: Confluent Platform with Docker Compose | this site |
| [ibmas-confluent-openshift](https://github.com/aseelert/ibmas-confluent-openshift) | The same demo on OpenShift with Confluent for Kubernetes and Confluent Manager for Flink | [site](https://aseelert.github.io/ibmas-confluent-openshift/) |
| [ibmas-datagen-insurance](https://github.com/aseelert/ibmas-datagen-insurance) | The test data generator. It is built and published there; how to build it yourself is documented there | [site](https://aseelert.github.io/ibmas-datagen-insurance/) |
| [aseelert/insurance-data-generator](https://hub.docker.com/r/aseelert/insurance-data-generator) | Docker Hub image of the generator (amd64 and arm64) | |

!!! note "Where the data comes from"
    All data in this stack is produced by the insurance data generator image from Docker Hub. This repository contains no application source and no Dockerfile for it. To change the generator or build your own image, use the generator repository.

This compose file is based on [confluentinc/cp-all-in-one](https://github.com/confluentinc/cp-all-in-one).
