# Differences to the OpenShift variant

The [OpenShift variant](https://github.com/aseelert/ibmas-confluent-openshift) ([site](https://aseelert.github.io/ibmas-confluent-openshift/)) runs the same demo on OpenShift with Confluent for Kubernetes (CFK) and Confluent Manager for Apache Flink (CMF). This repository keeps the story, topic names and data model, and changes the platform.

| Topic | OpenShift variant | This repository |
|---|---|---|
| Runtime | OpenShift 4.20, CFK operator, custom resources | Docker Compose, one container per service |
| Kafka | 3 KRaft controllers, 3 brokers, replication factor 3, min ISR 2 | one KRaft node with both roles, replication factor 1 |
| Security | SASL/PLAIN over TLS, routes | PLAINTEXT on localhost, no TLS, no logins except PostgreSQL |
| Schema Registry | 2 replicas, HTTPS | 1 instance, HTTP |
| Connect | 2 workers, plugins installed at pod start (7 to 15 minutes) | 1 worker, plugins baked into the image at build time (about 1 minute to start) |
| Flink | Confluent Manager for Apache Flink, `cp-flink-sql` 2.3, one cluster per statement, Kafka and Schema Registry catalogs | open source Flink 2.3.1, one session cluster, tables declared by hand, all INSERTs in one job |
| Flink SQL | Confluent dialect (`DISTRIBUTED INTO`, `changelog.mode`, `FROM_CHANGELOG`, catalog tables) | open source dialect (`upsert-kafka`, `debezium-avro-confluent`, explicit `CREATE TABLE`) |
| Flink checks (generator and `validate`) | statements and their phase, read through the CMF REST API (`CMF_URL`) | the job and its state, read through the Flink REST API (`FLINK_REST_URL`) |
| PostgreSQL | `quay.io/sclorg/postgresql-18-c9s`, shared volume, retail and insurance databases | `postgres:18`, insurance database only |
| Retail demo | included (orders, sales by country) | not included |
| Generator | 2 replicas, CronJob every minute that loops every 10 s | one container, optional `stream` profile that loops every 10 s |
| Generator image | `docker.io/aseelert/insurance-data-generator` | same image, pulled from Docker Hub |
| Control Center | 2.7.1 with CFK | 2.7.1 with Prometheus and Alertmanager containers |
| Kafka UI | Kafbat UI | Kafbat UI, read only, on port 8080 |
| Lifecycle tool | `cfctl`, Helm | `bin/demo`, compose |

What stays the same: the Confluent Platform and connector versions, the topic names (`insurance.bronze.*`, `insurance.silver.*`, `insurance.gold.*`), the four data quality rules, the PostgreSQL schema, the Debezium connector settings (publication `dbz_insurance`, slot `debezium_insurance`, topic router) and the Avro subjects.

!!! warning "Not production"
    One broker, no replication, no authentication and no TLS. This stack is for learning and demos on your own machine.
