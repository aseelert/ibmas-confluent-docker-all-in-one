# Quick start

## Requirements

| | Minimum | Comfortable |
|---|---|---|
| Docker memory | 6 GiB (default stack) | 10 GiB or more (with Flink) |
| CPU | 4 | 6 or more |
| Disk | 8 GiB for images | 15 GiB |
| Architecture | amd64 or arm64 | |

The default stack used about 4.3 GiB of memory, and about 5.9 GiB with Flink (measured on OrbStack, see [Operations](operations.md#resource-sizing)). Check what your Docker has with `docker info --format '{{.MemTotal}}'`.

## 1. Install a container runtime

=== "OrbStack (macOS)"

    ```bash
    brew install --cask orbstack
    ```

    Start OrbStack once. It sets the Docker context `orbstack`, and the `docker` and `docker compose` commands work from then on. OrbStack uses memory only as containers need it, so there is nothing to size.

=== "Docker Desktop"

    Install Docker Desktop and raise Resources, Memory to at least 8 GiB.

=== "Linux"

    Install Docker Engine with the compose plugin. Nothing else is needed.

## 2. Start the stack

```bash
git clone https://github.com/aseelert/ibmas-confluent-docker-all-in-one.git
cd ibmas-confluent-docker-all-in-one
cp .env.example .env            # optional, every value has a default
bin/demo up
```

The first start builds the Connect image (it downloads the two connector plugins) and pulls the images (about 7 GB on disk including Flink; the Connect image shares layers with the Confluent base image). After that, a start takes about two minutes. Compose waits for each service to be healthy before it starts the next.

Register the Debezium connector and its topics:

```bash
bin/demo connector
```

## 3. Open the UIs

| What | URL |
|---|---|
| Control Center | <http://localhost:9021> |
| Insurance generator (UI and API) | <http://localhost:8087> |
| Schema Registry | <http://localhost:8081/subjects> |
| Kafka Connect REST | <http://localhost:8083/connectors> |
| Flink web UI (profile `flink`) | <http://localhost:8082> |
| PostgreSQL | `localhost:5432`, database `insurance`, user `postgres`, password `confluent` |

Every password in this demo is `confluent`. It is a lab convention, not a secret. Do not expose these ports beyond your laptop.

## 4. Generate data

Open <http://localhost:8087>, choose a size on the Demo page, switch PostgreSQL and Kafka on, and press the button. [The walkthrough](demo.md) shows what to look at.

## 5. Add Flink

```bash
bin/demo flink
```

This builds the Flink image, starts the job manager and task manager, creates the silver and gold topics and submits the SQL in `flink-sql/` as one job.

## 6. Check everything

```bash
bin/demo validate
```

Stop or remove it again:

```bash
bin/demo down      # stop, keep the data
bin/demo reset     # asks, then deletes the containers and volumes of this project only
```
