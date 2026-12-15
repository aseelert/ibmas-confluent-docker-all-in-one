# Check that it works

Go through the pages in this order. Each part says where to click and what you should see. The screenshots were taken after data had flowed through the stack.

## 1. Insurance generator: <http://localhost:8087>

**Connections.** Click Connections in the left bar. The status says **5 ready**: PostgreSQL, Kafka, Schema Registry, Debezium and Flink SQL are green, and the box at the top says "Nothing to fix". Only Oracle is off, which is expected: it is optional. Started with `--profile oracle`, it is green as well and the status says **6 ready**.

![Connections page: 5 ready, the data flow with PostgreSQL, Debezium, Kafka, Schema Registry and Flink SQL ready, nothing to fix](assets/screenshots/generator-connections.png)

*What it proves: the generator can reach PostgreSQL, Kafka and Schema Registry, Debezium is reading the database, and the Flink job runs. The generator reads Flink through its REST API (`FLINK_REST_URL`, already set in `docker-compose.yml`).*

!!! note "Started without Flink?"
    Without `--profile flink` the Flink card is grey and says *Flink is not started*. That is not an error. Start it any time with `bin/demo flink`; the card turns green at the next check.

**Generate and send.** Click Demo, choose 2,000 customers, keep PostgreSQL and Kafka switched on, and press **Generate and send**. The dark card then shows the real numbers of the run, and the tiles show how many customers broke each data quality rule on purpose. Below, **Where the rows travel** follows the run through every station, up to Flink SQL (the violations it found) and Silver and Gold (the clean rows).

![Demo page after a run of 2,000 customers: 1,772 clean, 228 with a defect; the stations PostgreSQL, Debezium, Kafka, Flink SQL and Silver and Gold all count this run](assets/screenshots/generator-demo.png)

*What it proves: you control the size and the share of bad data, the same data goes to PostgreSQL and Kafka at once, and Flink sorts it into clean rows and violations within seconds.*

**Live stream.** Click Live stream and press **Run one round now**, or **Start repeating** to send 5 new customers every 10 seconds. The picture shows the rows travelling through PostgreSQL, Debezium, Schema Registry, the topics and Flink SQL into Silver, Gold and Violations.

![Live stream page: the rows of one round travel through PostgreSQL, Debezium, Schema Registry and the topics, Flink SQL joins and checks them, Silver, Gold and Violations count them](assets/screenshots/generator-stream.png)

*What it proves: new rows in PostgreSQL turn into change events in Kafka, and Flink turns them into clean and rejected rows, within seconds.*

**Analytics.** Click Analytics to see what the silver topic holds: correct customers, age, income and marital status, built from the Flink output.

![Analytics page with charts built from the silver topic](assets/screenshots/generator-analytics.png)

*What it proves: Flink wrote the silver topic, and the generator can read it.*

**Validate pipeline.** Switch to Expert at the top, open Validate pipeline and press **Run validation**. Or run it in the terminal with `bin/demo validate`. A healthy run looks like this (shortened):

```text
PASS  postgres.wal_level          wal_level=logical
PASS  postgres.slot               slot active=True, unconsumed WAL 0.00 MB
PASS  topic.insurance.bronze.customers   3 partitions, RF 1, min.isr 1, under-replicated 0
PASS  schema.insurance.bronze.customers-value   version 1, AVRO
PASS  connect.connector           connector RUNNING, tasks ['RUNNING']
PASS  flink.insurance-pipeline    job RUNNING: running, 14 of 14 tasks running
PASS  reconcile.cdc.customers     PostgreSQL 310 rows, CDC topic insurance.bronze.customers holds 332 events
PASS  reconcile.curated.customers 579 events vs 310 rows in PostgreSQL
PASS  reconcile.governance        30 customers have a defect in PostgreSQL (...), 76 violation events in Kafka
SKIP  generator.last_run          this pod has not run a round yet; ...
{"pass": 34, "warn": 0, "fail": 0, "skip": 1}
```

![Validate pipeline page after a run: Passed, 35 passed, 0 warnings, 0 failed, 0 skipped](assets/screenshots/generator-validate.png)

*What it proves: from the database through Flink to the silver topics, the numbers match. **0 failed** is what counts.*

* The one `SKIP` in the terminal (`generator.last_run`) only means the `bin/demo validate` process itself has not sent a round; on the page it passes once you ran a round there.
* Without Flink (no `--profile flink`) the Flink check and the silver and gold checks are skipped: `{"pass": 24, "warn": 0, "fail": 0, "skip": 11}` in a test run. Skipped means "not in this setup", not "broken".

## 2. Kafbat UI: <http://localhost:8080>

Kafbat UI is a read-only window into Kafka.

**Topics.** Click Topics, switch off "Show Internal Topics" and type `insurance` in the search box. You should see the bronze topics (and the silver and gold topics once Flink runs) with their message counts.

![Kafbat UI topics list with the insurance topics and message counts](assets/screenshots/kafbat-topics.png)

*What it proves: Debezium and the generator filled the bronze topics, and Flink filled silver and gold.*

**A message.** Open `insurance.silver.customers`, then the Messages tab. Messages are shown as readable data because Kafbat reads the format from Schema Registry. A silver customer looks like this (fake data; no name, e-mail or address is kept in silver):

```json
{"source_system":"postgres","cust_id":2204,"email_domain":"white.net","marital_status":"Single",
 "date_of_birth":"1997-08-07","age":29,"annual_income":69473.36,"change_type":"UPSERT","locale":"en"}
```

**Schema Registry.** Click Schema Registry. Every topic has a `-key` and a `-value` subject.

![Kafbat UI Schema Registry subjects](assets/screenshots/kafbat-schemas.png)

*What it proves: the data formats are registered, so any consumer can read the topics.*

## 3. Control Center: <http://localhost:9021>

**Cluster overview.** The home page should show 1 cluster, 1 broker and 1 Connect cluster, all healthy.

![Control Center home with one healthy cluster](assets/screenshots/c3-home.png)

*What it proves: the broker and Connect are up and Control Center sees them.* Metrics charts need a minute or two of data before they fill.

**Connect.** Click Connect in the left menu. The cluster `connect-default` should show 1 running connector (the Debezium connector `insurance-postgres`).

![Control Center Connect page with one running connector](assets/screenshots/c3-connect.png)

*What it proves: Debezium is running and nothing has failed.*

## 4. Flink: <http://localhost:8082> (only with Flink)

Click Jobs, then Running Jobs. You should see `insurance-pipeline` with status RUNNING. It is one job that contains all the silver and gold statements.

![Flink dashboard with the running insurance-pipeline job](assets/screenshots/flink-jobs.png)

*What it proves: Flink reads the bronze topics and writes silver and gold.* If the list is empty, run `bin/demo flink`.

All four parts look right? Then everything works. Continue with the [walkthrough](demo.md) or [data lineage](lineage.md) to see how the data moves, or go to [Stop and clean up](cleanup.md).
