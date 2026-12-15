# Operations

## Start, stop, remove

| Command | Effect |
|---|---|
| `bin/demo up [--profile flink]` | build what is needed, start, print the URLs |
| `bin/demo down` | stop and remove the containers, keep all volumes (Kafka, PostgreSQL, Control Center) |
| `bin/demo status` | state and health of every container |
| `bin/demo logs [service]` | follow logs |
| `bin/demo reset` | ask for `yes`, then run `docker compose down -v --remove-orphans` for the project `confluent-demo` |

`reset` and `down` only touch this compose project (its containers, network and named volumes). They never run `docker system prune` and never touch other projects.

Volumes: `broker-data`, `pg-data`, `c3-config`, `c3-data`, `datagen-output`. List them with `docker volume ls --filter label=com.docker.compose.project=confluent-demo`.

## Re-running

* `bin/demo connector` can run any number of times (it uses `PUT /connectors/<name>/config`).
* `bin/demo flink` does not submit a second copy when a job is already running. `bin/demo flink --force` stops the running job with a savepoint and starts the new job from it. Nothing is read twice, so the violations are not written again. When no savepoint is possible (for example the job state is gone), it reads the topics from the start (`scan.startup.mode=earliest-offset`) and the violations history gets duplicates.
* A Flink job keeps its state inside the task manager only. The Flink containers do not resubmit the job when they restart (not tested); run `bin/demo flink` again. `bin/demo flink` keeps Flink containers that already run (recreating them would lose the job state); after a change of `docker-compose.yml` or `flink/`, run `docker compose --profile flink up -d --build` yourself. The upsert tables converge to the same result because the topics are read from the beginning.

## Upgrade versions

1. Change the tag in `.env` (see [Services and ports](services.md#versions-and-tags)).
2. `docker compose pull && bin/demo up`. The Connect image is built again when `CP_VERSION` changes.
3. Order for Confluent Platform: broker first, then Schema Registry, Connect, Control Center. With one broker there is a short outage while it restarts.

Keep the broker, Schema Registry and Connect on the same Confluent Platform version. Control Center 2.7.x is the line for Confluent Platform 8.4. A Kafka metadata version bump is not needed for a demo.

## Resource sizing

Measured with `docker stats --no-stream` on OrbStack (macOS, Apple Silicon, 15.7 GiB available to Docker), a few minutes after start with about 4,000 customers loaded:

| Service | Memory |
|---|---|
| broker (heap 1g) | 1.3 to 1.4 GiB |
| connect (heap 1g) | 1.5 GiB |
| control-center | 0.75 GiB |
| schema-registry (heap 256m) | 0.45 GiB |
| kafka-ui | 0.4 GiB |
| prometheus, alertmanager | 0.1 GiB |
| postgres | 0.05 GiB |
| datagen | 0.1 GiB |
| **default stack** | **about 4.7 GiB** |
| flink job manager and task manager | 0.6 and 0.9 GiB |
| **with profile flink** | **about 6.2 GiB** |

Plan for 6 GiB without Flink and 8 GiB with it on Docker Desktop, where the VM size is fixed. To save memory:

* Stop Control Center, Prometheus and Alertmanager when you do not need the UI: `docker compose stop control-center prometheus alertmanager` (about 1.3 GiB with kafka-ui).
* Lower `CONNECT_HEAP` to `512m` and `BROKER_HEAP` to `768m` in `.env`. This is enough for a few thousand customers; a long running stream may need more.
* Do not start the `flink` and `stream` profiles.

## Passwords

Every account uses `STACK_PASSWORD` (default `confluent`): the PostgreSQL roles `postgres`, `datagen` and `debezium`. Control Center has no login in this stack. Change the value in `.env` before the first start; PostgreSQL stores it in its volume, so a later change needs `bin/demo reset` or `ALTER ROLE`.

## Connect from your own tools

| Client | Address |
|---|---|
| Kafka clients on the host | `localhost:9092` (PLAINTEXT) |
| Clients in another compose project on the same Docker | join the network `confluent-demo_default` and use `broker:29092` |
| Schema Registry | `http://localhost:8081` |
| PostgreSQL | `psql -h localhost -U postgres insurance` |
