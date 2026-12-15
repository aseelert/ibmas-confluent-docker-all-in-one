# Troubleshooting

These are real findings from building and testing this stack on OrbStack with Docker 29.

## A port is already in use

`bind: address already in use` on start. Set another host port in `.env` (`PORT_POSTGRES=15432`) and run `bin/demo up` again. A local PostgreSQL on 5432 is the usual cause.

## Services stay `unhealthy` with exit code 127

The Schema Registry and Kafka Connect images contain no `curl`. The health checks in `docker-compose.yml` therefore use a plain HTTP request over bash (`/dev/tcp`). If you add your own health check to these images, do not rely on `curl` or `which`.

## Prometheus and Alertmanager exit at once

```text
open /mnt/config/prometheus-generated.yml: no such file or directory
```

Control Center next gen needs the files `prometheus-generated.yml`, `alertmanager-generated.yml` and the rule files in a shared directory. The upstream example bind-mounts a folder from the repository. Here the one-shot service `c3-config-init` copies `config/c3/` into the volume `c3-config` before they start.

## Debezium task fails: `MonitoringProducerInterceptor cannot be found`

The upstream example sets the monitoring interceptors on Connect. In `cp-server-connect:8.4.1` the jar `monitoring-interceptors-8.4.1.jar` does not exist any more, so every producer fails. This stack leaves the interceptors out. Control Center next gen reads metrics through Prometheus, so nothing is lost for the broker and topic views.

## Producers fail with `NotEnoughReplicas` (not observed, set up in advance)

One broker cannot satisfy a replication factor or min ISR above 1. The generator defaults (`KAFKA_REPLICATION_FACTOR=3`, `KAFKA_MIN_ISR=2`) are set to 1 in the compose file, and the connector creates topics with replication factor 1. If you point another client at this broker, use 1 as well.

## The connector is `RUNNING` but there are no topics or events

`topic.creation.enable` is `false`, so the topics must exist. `bin/demo connector` creates `insurance.bronze.customers` and `insurance.bronze.policies` first. If you register the connector by hand, create them first.

## A new PostgreSQL volume with an old connector

The Debezium offset (LSN) lives in the Connect offsets topic. After you delete only the `pg-data` volume the task fails with `... no longer available on the server`. Either remove everything (`bin/demo reset`) or reset the offsets: `PUT /connectors/insurance-postgres/stop`, `DELETE /connectors/insurance-postgres/offsets`, `PUT /connectors/insurance-postgres/resume`.

## PostgreSQL 18 volume path (precaution, not observed)

PostgreSQL 18 keeps its data under `/var/lib/postgresql/18/...`. Mount the volume at `/var/lib/postgresql`, not `/var/lib/postgresql/data` (as the compose file does). With the old path the image starts a fresh cluster in an anonymous volume.

## Flink: tables must be declared by hand

Open source Flink has no Kafka catalog and no Schema Registry catalog, so every source and sink is a `CREATE TABLE` in `flink-sql/`. The Confluent-only options (`DISTRIBUTED INTO`, `changelog.mode`, `kafka.*`) are not available. The Debezium topics are read twice: as a `debezium-avro-confluent` table (a changelog, for silver) and as a plain `avro-confluent` table (the envelope, for the append-only violations).

## Flink: the job is gone after a restart

The job state lives inside the task manager and no restart policy resubmits the job (not tested after a restart). Run `bin/demo flink` again.

## Flink: silver and gold are empty or late

* The job writes at its checkpoints, every 10 seconds. Wait a moment.
* Check the job: <http://localhost:8082>, tab Exceptions.
* The sources read from the earliest offset. When a topic was deleted and created again, cancel the job in the Flink UI (or the REST API) and run `bin/demo flink`: `--force` would resume from the savepoint and its old offsets.

## The generator says "Flink is not started", or `validate` skips Flink

The generator reads the Flink jobs through the JobManager REST API (`FLINK_REST_URL: http://flink-jobmanager:8081` in `docker-compose.yml`). When the Flink containers are not running (no `--profile flink`), that name does not exist, so the Flink card is grey and the Flink, silver and gold checks are skipped. Start Flink with `bin/demo flink`.

The Flink card is red, or `flink.insurance-pipeline` fails:

* No job: `bin/demo flink` submits it. A job that ended (FINISHED, CANCELED, FAILED) does not process data; submit it again with `bin/demo flink --force`. Older cancelled copies of the job are ignored, only the newest counts.
* "no TaskManager is registered": `docker compose --profile flink up -d flink-taskmanager`.

## Apple Silicon and the generator image

All current tags (`2.0.2`, `2.0.1`, `2.0.0`, `latest` and the old name `CFK-ORA-PG`) are multi-arch: Docker picks the arm64 image on Apple silicon by itself. No `platform:` line is needed.

## Image pulls fail with `toomanyrequests`

Docker Hub allows 100 anonymous pulls per 6 hours per IP. Run `docker login` once.

## `No such image` during the first start

Seen once in a test from scratch, with the Oracle image (9.5 GB) downloading at the same time: `bin/demo up` stopped with
`Error response from daemon: No such image: confluentinc/cp-enterprise-control-center-next-gen:2.7.1`. Compose had found
the image at the start and did not download it, and it was removed from the computer before its container was created (by a
clean-up such as `docker image prune -a` while the demo was stopped). Run `bin/demo up` again: it downloads what is missing and
starts the rest.

## Oracle

See [Oracle (optional)](oracle.md#when-something-goes-wrong).

## Flink job is `RESTARTING` right after the first submit

A source topic did not exist yet. The generator creates `insurance.bronze.customers_direct` and `policies_direct` only on its first send, and Debezium topics are created by `bin/demo connector`. A Flink Kafka source fails while its topic is missing and retries. `bin/demo flink` now creates all four bronze topics before it submits the SQL, and the job recovers on its own as soon as the topics exist (found in a clean start test).
