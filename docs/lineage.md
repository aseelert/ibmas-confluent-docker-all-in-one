# Data lineage

This page shows where every topic comes from and what happens on the way. Read it left to right: sources on the left, gold results on the right. Every purple box is one SQL statement you can find in `flink-sql/`.

```mermaid
flowchart LR
  classDef src fill:#e5e7eb,stroke:#6b7280,color:#111827
  classDef bronze fill:#d9a066,stroke:#8a5a2b,color:#1f1306
  classDef silver fill:#b7bec7,stroke:#6b7280,color:#111827
  classDef gold fill:#e6c14f,stroke:#9a7b12,color:#2a2005
  classDef flink fill:#6047ff,stroke:#3b2bb3,color:#ffffff

  GEN[Generator]:::src
  PG[(PostgreSQL)]:::src

  subgraph Bronze
    BC[customers]:::bronze
    BP[policies]:::bronze
    BD[customers_direct]:::bronze
  end

  subgraph Flink
    F10[10 merge<br/>4 rules]:::flink
    F11[11 violations]:::flink
    F12[12 join]:::flink
    F20[20 aggregate]:::flink
  end

  subgraph Silver
    SC[customers]:::silver
    SV[violations]:::silver
    SP[policies_enriched]:::silver
  end

  subgraph Gold
    GK[customer_kpis]:::gold
    GS[income_by_segment]:::gold
    GM[customers_per_minute]:::gold
  end

  GEN -->|rows| PG
  GEN -->|Avro| BD
  PG -->|CDC| BC
  PG -->|CDC| BP
  BC --> F10
  BD --> F10
  BC --> F11
  BD --> F11
  BP --> F12
  F10 --> SC
  F11 --> SV
  SC --> F12
  F12 --> SP
  SC --> F20
  F20 --> GK
  F20 --> GS
  F20 --> GM
```

Topic names start with `insurance.<layer>.`, for example `insurance.silver.customers`. The Flink statement `20` is three statements (KPIs, segments, per minute) shown as one box.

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
