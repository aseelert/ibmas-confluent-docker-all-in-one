# Data lineage

This page shows where every topic comes from and what happens on the way. Read it left to right: sources on the left, gold results on the right. Every purple number is a SQL file in `flink-sql/`, explained further down.

--8<-- "docs/snippets/lineage-insurance.html"

Topic names start with `insurance.<layer>.`, for example `insurance.silver.customers`. File `20` holds the three gold statements (KPIs, segments, per minute). All statements run together as one Flink job, `insurance-pipeline`.

## Topics at a glance

| Topic | Produced by | Read by | Key | Format |
|---|---|---|---|---|
| `insurance.bronze.customers` | Debezium | Flink 10, 11 | customer id | Avro, Debezium envelope |
| `insurance.bronze.policies` | Debezium | Flink 12 | contract id | Avro, Debezium envelope |
| `insurance.bronze.customers_direct` | generator | Flink 10, 11 | none | Avro |
| `insurance.silver.customers` | Flink 10 | Flink 12, 20 | source system + customer id | Avro, upsert, compacted |
| `insurance.silver.violations` | Flink 11 | generator checks | none | Avro, append |
| `insurance.silver.policies_enriched` | Flink 12 | | contract id | Avro, upsert, compacted |
| `insurance.gold.customer_kpis` | Flink 20 | | source system | Avro, upsert, compacted |
| `insurance.gold.income_by_segment` | Flink 20 | | segment type + segment | Avro, upsert, compacted |
| `insurance.gold.customers_per_minute` | Flink 20 | | source system + minute | Avro, upsert, compacted |

## The SQL, step by step

The code below is included from the real files, so it always matches what runs.

### 01 Sources

Declares the four bronze topics as Flink tables, because open source Flink has no catalog that finds them. The Debezium topic is declared twice: once as a changelog (inserts, updates, deletes) and once as a plain envelope for the audit trail.

```sql
--8<-- "flink-sql/01-sources.sql"
```

### 02 Sinks

Declares the silver and gold topics as Flink tables. Keyed ones use `upsert-kafka`: one record per key, a removed key becomes a tombstone.

```sql
--8<-- "flink-sql/02-sinks.sql"
```

### 03 Views

Brings the PostgreSQL and the direct Kafka customers into one shape, so the same rules can run on both.

```sql
--8<-- "flink-sql/03-views.sql"
```

### 10 Silver customers

Reads the CDC changelog and the direct feed, keeps only customers that pass all four rules, and writes `insurance.silver.customers`. A customer who later breaks a rule disappears from silver again.

```sql
--8<-- "flink-sql/10-silver-customers.sql"
```

### 11 Violations

Reads the same customers and writes one row per broken rule into `insurance.silver.violations`.

```sql
--8<-- "flink-sql/11-silver-violations.sql"
```

### 12 Policies enriched

Reads `insurance.bronze.policies`, joins each policy with its customer from silver, and writes `insurance.silver.policies_enriched`. A policy whose customer is not in silver stays, with `customer_clean = false`.

```sql
--8<-- "flink-sql/12-silver-policies.sql"
```

### 20 Gold

Reads silver customers and keeps three aggregates up to date: KPIs per source, average income per segment, and new customers per minute.

```sql
--8<-- "flink-sql/20-gold.sql"
```
