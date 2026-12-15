# Data model

Topic and table names follow `<domain>.<layer>.<entity>`. The domain is `insurance`. Layers: **bronze** (raw as it arrives), **silver** (correct rows only, merged; rejected rows go to the violations topic), **gold** (aggregates for consumers), **ops** (technical). The names are the same as in the OpenShift variant.

## Flow

--8<-- "docs/snippets/lineage-insurance.html"

Read it from left to right; the purple numbers are the files in `flink-sql/` (see [Data lineage](lineage.md)). The
generator also writes one test message per check to `insurance.ops.healthcheck`.

| Topic | Written by | Kind | Key |
|---|---|---|---|
| `insurance.bronze.customers`, `insurance.bronze.policies` | Debezium `insurance-postgres` | CDC envelope (before, after, op) | row id |
| `insurance.bronze.customers_direct`, `insurance.bronze.policies_direct` | the generator's Kafka target | Avro rows | row id |
| `insurance.silver.customers` | Flink `10` (passes all 4 rules) | upsert | source_system + cust_id |
| `insurance.silver.violations` | Flink `11` (breaks a rule) | append | none |
| `insurance.silver.policies_enriched` | Flink `12` (left join) | upsert | contract_id |
| `insurance.gold.*` | Flink `20` (from silver) | upsert | see [Data lineage](lineage.md) |

## PostgreSQL

One instance, database `insurance`, schema `insurance`.

| Object | Name | Created by | Notes |
|---|---|---|---|
| Table | `insurance.customers`, `insurance.policies` | `datagen-init` (`python -m app.cli init-db`) | `REPLICA IDENTITY FULL`, foreign key from policies to customers |
| Publication | `dbz_insurance` | `datagen-init` | the list of tables whose changes PostgreSQL announces. Without it the connector has nothing to read. The `debezium` role does not own the tables, so the connector uses `publication.autocreate.mode=disabled` |
| Replication slot | `debezium_insurance` | the connector, on its first start | PostgreSQL's bookmark in the write-ahead log. An unused slot keeps WAL until the disk is full |
| Roles | `postgres`, `datagen`, `debezium` (`REPLICATION`) | `datagen-init` | all with the password from `STACK_PASSWORD` |

```sql
SELECT * FROM pg_publication_tables;
SELECT slot_name, active, pg_wal_lsn_diff(pg_current_wal_lsn(), restart_lsn) AS wal_behind FROM pg_replication_slots;
```

## Topics and Flink tables

| Name | Layer | Written by | Cleanup | Created by |
|---|---|---|---|---|
| `insurance.bronze.customers`, `insurance.bronze.policies` | bronze | Debezium | delete, 4 days | `bin/demo connector` |
| `insurance.bronze.customers_direct`, `insurance.bronze.policies_direct` | bronze | generator Kafka sink | delete, 4 days | the generator |
| `insurance.silver.customers` | silver | Flink | compact | `bin/demo flink` |
| `insurance.silver.violations` | silver | Flink | delete | `bin/demo flink` |
| `insurance.silver.policies_enriched` | silver | Flink | compact | `bin/demo flink` |
| `insurance.gold.customer_kpis`, `insurance.gold.income_by_segment` | gold | Flink | compact | `bin/demo flink` |
| `insurance.gold.customers_per_minute` | gold | Flink | compact | `bin/demo flink` |
| `insurance.ops.healthcheck` | ops | generator | delete | the generator |

Open source Flink does not create topics. `bin/demo flink` creates the output topics before it submits the SQL, with `cleanup.policy=compact` for the keyed upsert tables.

Avro subjects follow the topic name (`<topic>-key`, `<topic>-value`). Deleting a topic does not delete its subjects.

## Silver rules

A customer is rejected when any of these is true, evaluated from the real columns (never from the generator's own `governance` column):

| Rule | Condition |
|---|---|
| `missingmail` | e-mail is null |
| `wrongmail` | e-mail does not match `^[^@ ]+@[^@ ]+\.[^@ ]+$` |
| `missingmarital` | marital status is null |
| `outofrangeage` | age not between 18 and 90 |

Silver keeps no name, e-mail, phone or address, only `email_domain`, `age`, `marital_status`, `annual_income` and `locale`. Personal data exists only in PostgreSQL and the bronze topics.

## Direction of dependency

PostgreSQL to bronze to silver to gold. A change flows downstream only. Everything fed by PostgreSQL can be rebuilt by a new snapshot; `insurance.bronze.*_direct` and `insurance.silver.violations` cannot be rebuilt once their retention has passed. Slot, publication and topic names cannot be renamed in place: change them and run `bin/demo reset`.
