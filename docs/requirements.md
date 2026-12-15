# What you need

## Hardware

| | Without Flink | With Flink | With Flink and Oracle |
|---|---|---|---|
| Memory that Docker can use | 6 GiB | 8 GiB | 10 GiB |
| Memory the containers really use (measured) | about 4.7 GiB | about 6.2 GiB | about 7.9 GiB |
| CPU cores | 4 | 4, more is better | 4, more is better |
| Free disk space | 8 GiB | 10 GiB | 22 GiB (the Oracle image alone is 9.5 GB) |

A Mac or PC with 16 GB of memory is comfortable. The numbers were measured on a Mac with Apple Silicon running OrbStack. The first start downloads about 7 GB of images (they stay on disk afterwards), so use a decent connection.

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
