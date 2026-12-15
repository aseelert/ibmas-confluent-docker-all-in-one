# Start in 5 steps

Open a terminal. Every step is one or two commands.

## 1. Get the code

```bash
git clone https://github.com/aseelert/ibmas-confluent-docker-all-in-one.git
cd ibmas-confluent-docker-all-in-one
```

## 2. Create your settings file

```bash
cp .env.example .env
```

The `.env` file holds the few settings you may want to change. **Every value has a default, so you can skip this step and the demo still starts.** The ones that matter:

| Setting | Example | Needed? | What it does |
|---|---|---|---|
| `STACK_PASSWORD` | `confluent` | optional | the password of the PostgreSQL accounts. Change it before the first start |
| `PORT_POSTGRES` | `15432` | only if 5432 is taken | the port on your computer |
| `PORT_*` (others) | `PORT_C3=19021` | only if a port is taken | other ports, see [Services and ports](services.md) |
| `DATAGEN_TAG` | `2.0.2` | optional | the version of the data generator image |
| `BROKER_HEAP`, `CONNECT_HEAP` | `768m` | optional | lower them if your computer is short on memory |
| `COMPOSE_PROFILES`, `ORACLE_ENABLED` | `flink,oracle` and `true` | optional | start Flink and Oracle every time without `--profile` (commented out in `.env.example`) |

The data generator needs no extra settings. Its connection to PostgreSQL, Kafka and Schema Registry is already filled in inside `docker-compose.yml`, because it knows the names of the other containers. If you use the generator on its own somewhere else, it needs its own settings; see its [documentation](https://aseelert.github.io/ibmas-datagen-insurance/).

To see that every setting the generator gets is one it knows (a misspelled name would be ignored without a word):

```bash
bin/demo check-env
```

```text
OK    36 known settings set in the environment
OK    no unknown settings, every value is valid
```

These are the start values. What you later change on the generator's Connections page is stored in its volume and wins over them until you press **Reset** there; `bin/demo check-env` on a running stack lists such changes.

## 3. Start the stack

```bash
bin/demo up
```

The first start downloads images and builds the Connect image, which takes a few minutes. Later starts take about one to two minutes. Add `--profile flink` for the Flink part: `bin/demo up --profile flink`. Add `--profile oracle` for an Oracle database next to PostgreSQL, ready for the generator and for CDC: see [Oracle (optional)](oracle.md).

## 4. Wait, then check the status

```bash
bin/demo status
```

Wait until the services say `healthy` (or `Up`). The slowest ones are Kafka Connect and Control Center. If the stack is not ready, run the command again after a minute. Then register the connector that copies database changes into Kafka:

```bash
bin/demo connector
```

For Flink, run `bin/demo flink` as well. It builds and starts Flink and submits the SQL.

## 5. Open the web pages

`bin/demo urls` prints this table for you.

| What | URL | What it is for |
|---|---|---|
| Insurance generator | <http://localhost:8087> | create fake customers and send them |
| Kafbat UI | <http://localhost:8080> | look into topics, messages and schemas (read only) |
| Control Center | <http://localhost:9021> | the Confluent web console |
| Flink | <http://localhost:8082> | running Flink jobs (only with Flink) |
| Schema Registry | <http://localhost:8081/subjects> | the stored data formats |
| Kafka Connect | <http://localhost:8083/connectors> | the registered connectors |
| PostgreSQL | `localhost:5432` | user `postgres`, password `confluent`, database `insurance`; JDBC `jdbc:postgresql://localhost:5432/insurance` |
| Oracle | `localhost:1521/FREEPDB1` | only with `--profile oracle`: user `cdcdemo`, password `confluent`; JDBC `jdbc:oracle:thin:@//localhost:1521/FREEPDB1` |

There are no logins on the web pages. All passwords are `confluent`: this is a lab, not a secret. Do not open these ports to other computers.

Continue with [Check that it works](verify.md).
