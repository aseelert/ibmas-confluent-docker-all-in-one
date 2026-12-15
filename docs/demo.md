# Insurance demo walkthrough

The demo follows fake insurance customers and policies from the generator through PostgreSQL, Debezium and Kafka into Flink silver and gold tables.

--8<-- "docs/snippets/overview-flow.html"


Start the stack, register the connector, and start Flink first:

```bash
bin/demo up
bin/demo connector
bin/demo flink
```

## 1. Generate

1. Open <http://localhost:8087>. The page opens on **Demo**.
2. Choose the number of customers (start with 2,000), the language and the data quality. The quality presets plant four defects on purpose: missing e-mail, malformed e-mail, missing marital status and age outside 18 to 90.
3. Switch **PostgreSQL** and **Kafka** on. Oracle is only there when you started it with `--profile oracle` (see [Oracle (optional)](oracle.md)).
4. Press the button. The dark card shows the numbers of the job and the tiles show the customers per broken rule.

The same works through the API:

```bash
JOB=$(curl -s -X POST localhost:8087/generate -H 'Content-Type: application/json' \
  -d '{"locale":"en_US","record_count":2000}' | python3 -c 'import json,sys;print(json.load(sys.stdin)["job_id"])')
# generating takes a moment: wait until the job is completed, then send
until [ "$(curl -s localhost:8087/status/$JOB | python3 -c 'import json,sys;print(json.load(sys.stdin)["status"])')" = completed ]; do sleep 2; done
curl -s -X POST localhost:8087/send/postgres/$JOB
curl -s -X POST localhost:8087/send/kafka/$JOB
```

`POST /generate` only queues the job. Sending before it is `completed` answers `400 Job not completed`.

The endpoints, switches and environment variables are documented in the [generator documentation](https://aseelert.github.io/ibmas-datagen-insurance/).

## 2. PostgreSQL

```bash
docker compose exec postgres psql -U postgres -d insurance \
  -c 'select count(*) from insurance.customers' \
  -c 'select slot_name, active from pg_replication_slots'
```

You should see the customers and one active slot `debezium_insurance`.

## 3. Debezium and Kafka

`bin/demo connector` creates the topics `insurance.bronze.customers` and `insurance.bronze.policies` and registers the connector `insurance-postgres`. In Control Center open Connect, then the cluster, to see the connector and its task. Open Topics, then `insurance.bronze.customers`, to see events with `before`, `after`, `source` and `op` (`c` insert, `u` update, `d` delete, `r` snapshot).

Check the subjects:

```bash
curl -s localhost:8081/subjects
```

## 4. Flink silver and gold

`bin/demo flink` submits one Flink job with these INSERT statements:

| Output topic | What it holds |
|---|---|
| `insurance.silver.customers` | only customers that pass the four rules, from PostgreSQL and from the direct Kafka feed |
| `insurance.silver.violations` | the rejected customers, one row per broken rule |
| `insurance.silver.policies_enriched` | policy plus customer age; `customer_clean` is false while the customer is rejected or unknown |
| `insurance.gold.customer_kpis` | customers, average age and income per source system |
| `insurance.gold.income_by_segment` | average income per marital status and age group |
| `insurance.gold.customers_per_minute` | new customers per source and minute |

Open the Flink UI at <http://localhost:8082> to see the job, and Control Center to read the topics. The silver and gold topics are written when Flink takes a checkpoint (every 10 seconds), so a result can take up to that long to appear.

## 5. Stream continuously

```bash
docker compose --profile stream up -d datagen-stream
```

Every 10 seconds the loop inserts 5 customers and updates 3 rows, so Debezium shows `c` and `u` events and the gold numbers move. `STREAM_MAX_CUSTOMERS` (20,000) deletes the oldest customers above the limit, which produces `d` events.

## 6. Validate

```bash
bin/demo validate
```

This runs `python -m app.cli validate` inside the generator container: PostgreSQL settings, Kafka topics, Schema Registry subjects, the connector state, and whether the number of rows in PostgreSQL matches the CDC events. It also checks that the Flink job `insurance-pipeline` runs (through the Flink REST API) and that the silver topics and the violations match the rows in PostgreSQL. In a test run on OrbStack with Flink it reported 34 passed, 0 failed, 1 skipped (`generator.last_run`, see [Check that it works](verify.md)).
