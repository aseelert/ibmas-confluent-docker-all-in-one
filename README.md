# ibmas-confluent-docker-all-in-one

Confluent Platform on your laptop with Docker Compose: KRaft broker, Schema Registry, Kafka Connect with Debezium and Datagen, Control Center, PostgreSQL 18, optional Flink SQL, and an insurance test data generator. It works on OrbStack, Docker Desktop and Linux. It is the Docker twin of [ibmas-confluent-openshift](https://github.com/aseelert/ibmas-confluent-openshift), based on [confluentinc/cp-all-in-one](https://github.com/confluentinc/cp-all-in-one).

Documentation, with a step by step guide and screenshots: <https://aseelert.github.io/ibmas-confluent-docker-all-in-one/>

## Quick start

```bash
git clone https://github.com/aseelert/ibmas-confluent-docker-all-in-one.git && cd ibmas-confluent-docker-all-in-one
bin/demo up                    # add --profile flink for Flink SQL
bin/demo connector             # topics and the Debezium connector
```

Then open the generator at <http://localhost:8087>, Kafbat UI at <http://localhost:8080> and Control Center at <http://localhost:9021>. `bin/demo flink` starts the silver and gold pipeline, `bin/demo validate` checks everything end to end. Memory: about 4.7 GiB, about 6.2 GiB with Flink. All passwords are `confluent`.

## Related repositories

| Repository | What it is |
|---|---|
| [ibmas-confluent-docker-all-in-one](https://github.com/aseelert/ibmas-confluent-docker-all-in-one) | this repository, Docker Compose ([docs](https://aseelert.github.io/ibmas-confluent-docker-all-in-one/)) |
| [ibmas-confluent-openshift](https://github.com/aseelert/ibmas-confluent-openshift) | the same demo on OpenShift with Confluent for Kubernetes ([docs](https://aseelert.github.io/ibmas-confluent-openshift/)) |
| [ibmas-datagen-insurance](https://github.com/aseelert/ibmas-datagen-insurance) | the test data generator, built and published there; how to build it yourself is documented there ([docs](https://aseelert.github.io/ibmas-datagen-insurance/)) |
| [aseelert/insurance-data-generator](https://hub.docker.com/r/aseelert/insurance-data-generator) | the Docker Hub image (amd64 and arm64) this stack pulls |

The data for this stack is generated with that image. There is no application source in this repository.

## Layout

| Path | Purpose |
|---|---|
| `docker-compose.yml` | the stack, project `confluent-demo`, profiles `flink` and `stream` |
| `.env.example` | tags, ports, heap sizes, password |
| `bin/demo` | up, down, status, connector, flink, validate, logs, urls, reset |
| `connect/Dockerfile` | Connect with Debezium and Datagen installed |
| `flink/Dockerfile`, `flink-sql/` | open source Flink with Kafka and Avro jars, the silver and gold SQL |
| `config/` | Debezium connector, Control Center Prometheus files |
| `docs/`, `mkdocs.yml` | documentation site |

## Credits

Compose file based on cp-all-in-one by Confluent, which has no licence file, so no text of it is copied. Not affiliated with Confluent. See the [credits](https://aseelert.github.io/ibmas-confluent-docker-all-in-one/credits/) page.

## License

The files of this repository are under the [Apache License 2.0](LICENSE). The images it starts keep their own licenses:
Confluent Platform (broker, Schema Registry, Connect, Control Center) is under Confluent's licenses (enterprise features need
a Confluent license after the trial period), Oracle Database Free under Oracle's Free Use Terms, Debezium, Apache Flink,
Kafbat UI and PostgreSQL under their open source licenses.
