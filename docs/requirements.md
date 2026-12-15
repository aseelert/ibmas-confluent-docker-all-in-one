# What you need

## Hardware

| | Without Flink | With Flink | With Flink and Oracle |
|---|---|---|---|
| Memory that Docker can use | 6 GiB | 8 GiB | 10 GiB |
| Memory the containers really use (measured) | about 4.7 GiB | about 6.2 GiB | about 8.2 GiB |
| CPU cores | 4 | 4, more is better | 4, more is better |
| Free disk space | 8 GiB | 10 GiB | 22 GiB (the Oracle image alone is 9.5 GB) |

A Mac or PC with 16 GB of memory is comfortable. The numbers were measured on the Mac below. The first start downloads about 7 GB of images (they stay on disk afterwards), so use a decent connection.

### The machine the numbers come from

Everything on this site was tested on one machine. A smaller one works as long as Docker gets the memory in the table above.

| | |
|---|---|
| Computer | MacBook Pro (model Mac16,5), Apple M4 Max, 14 CPU cores (10 performance, 4 efficiency), 36 GB memory |
| Operating system | macOS 26.6 |
| Container runtime | OrbStack 2.2.4 with Docker Engine 29.8 and Docker Compose 5.5 |
| What Docker could use | 14 CPU cores and 15.7 GiB memory (OrbStack's default limit on this Mac) |
| Start from zero | `bin/demo up --profile flink --profile oracle` ready after 80 seconds, with the images already on disk; Oracle alone needs about 50 seconds |

Memory of each container, measured on 15 December 2026 with Flink and Oracle, after 3,000 customers and a streaming round
(`docker stats`):

| Container | Memory |
|---|---|
| Oracle | 2.05 GiB |
| Kafka Connect (Debezium) | 1.47 GiB |
| Kafka broker | 1.40 GiB |
| Flink TaskManager | 0.91 GiB |
| Control Center | 0.72 GiB |
| Flink JobManager | 0.63 GiB |
| Schema Registry | 0.45 GiB |
| Kafbat UI | 0.34 GiB |
| Insurance generator | 0.11 GiB |
| Prometheus | 0.09 GiB |
| PostgreSQL | 0.05 GiB |
| Alertmanager | 0.02 GiB |
| **All 12 containers** | **8.24 GiB** |

## Software

You need a container runtime and nothing else.

| Software | Version | Notes |
|---|---|---|
| OrbStack (macOS, recommended) or Docker Desktop | OrbStack 2.x, or Docker Desktop 4.x | OrbStack is lighter and uses memory only when containers need it. On Linux, Docker Engine works as well |
| Docker Engine | 24 or newer | tested with 29.8 |
| Docker Compose | v2 (the `docker compose` command, not `docker-compose`) | tested with 5.5 |
| curl, git, bash | any recent version | already on macOS and Linux |

Python is not needed on your machine. Everything else runs in containers. An OpenShift cluster is not needed either; that is the [other repository](https://github.com/aseelert/ibmas-confluent-openshift).

## Check what you have

```bash
docker version                 # shows a Client and a Server section
docker compose version         # Docker Compose version v2 or newer
docker info --format '{{.MemTotal}}'   # memory Docker can use, in bytes (8 GiB = 8589934592)
```

=== "OrbStack"

    OrbStack takes memory as needed, up to a limit. Check it under Settings, then System: "Memory limit" should be at least 8 GiB. The default (about two thirds of your memory) is fine on a 16 GB Mac.

=== "Docker Desktop"

    Open Settings, then Resources. Set Memory to at least 8 GiB and apply.

Install OrbStack on macOS with `brew install --cask orbstack` and start it once.

## Ports that must be free

The stack uses these ports on your computer: 8080, 8081, 8082, 8083, 8087, 9021, 9090, 9092, 9093 and 5432. A PostgreSQL that already runs on your machine on 5432 is the most common clash. Check with:

```bash
lsof -iTCP -sTCP:LISTEN -P | grep -E ':(8080|8081|8082|8083|8087|9021|9090|9092|9093|5432)\b'
```

No output means all are free. If one is taken, you can change it in `.env` in step 2 of the next page.
