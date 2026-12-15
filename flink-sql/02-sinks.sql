-- Silver and gold tables. Each one is a Kafka topic (created by `bin/demo flink`, compacted where it is keyed).
-- upsert-kafka writes one record per key; a key that is removed from the result becomes a tombstone.

CREATE TABLE silver_customers (
  `source_system` STRING, `cust_id` BIGINT, `email_domain` STRING, `marital_status` STRING, `date_of_birth` DATE,
  `age` INT, `annual_income` DOUBLE, `change_type` STRING, `changed_at` BIGINT, `locale` STRING,
  PRIMARY KEY (`source_system`, `cust_id`) NOT ENFORCED
) WITH (
  'connector' = 'upsert-kafka', 'topic' = 'insurance.silver.customers',
  'properties.bootstrap.servers' = 'broker:29092', 'properties.group.id' = 'flink-silver-customers',
  'key.format' = 'avro-confluent', 'key.avro-confluent.url' = 'http://schema-registry:8081',
  'value.format' = 'avro-confluent', 'value.avro-confluent.url' = 'http://schema-registry:8081'
);

CREATE TABLE silver_policies_enriched (
  `contract_id` BIGINT, `cust_id` BIGINT, `policy_type` STRING, `policy_status` STRING, `premium_amount` DOUBLE,
  `coverage_amount` DOUBLE, `claim_count` INT, `policy_start_date` DATE, `policy_end_date` DATE, `customer_age` INT,
  `customer_clean` BOOLEAN, `change_type` STRING, `changed_at` BIGINT,
  PRIMARY KEY (`contract_id`) NOT ENFORCED
) WITH (
  'connector' = 'upsert-kafka', 'topic' = 'insurance.silver.policies_enriched',
  'properties.bootstrap.servers' = 'broker:29092',
  'key.format' = 'avro-confluent', 'key.avro-confluent.url' = 'http://schema-registry:8081',
  'value.format' = 'avro-confluent', 'value.avro-confluent.url' = 'http://schema-registry:8081'
);

-- Append only audit trail of rejected rows.
CREATE TABLE silver_violations (
  `entity` STRING, `source_system` STRING, `entity_id` BIGINT, `rule` STRING, `detail` STRING, `detected_at` BIGINT
) WITH (
  'connector' = 'kafka', 'topic' = 'insurance.silver.violations',
  'properties.bootstrap.servers' = 'broker:29092',
  'format' = 'avro-confluent', 'avro-confluent.url' = 'http://schema-registry:8081'
);

CREATE TABLE gold_customer_kpis (
  `source_system` STRING, `customers` BIGINT, `avg_age` DOUBLE, `avg_income` DOUBLE, `total_income` DOUBLE, `updated_at` BIGINT,
  PRIMARY KEY (`source_system`) NOT ENFORCED
) WITH (
  'connector' = 'upsert-kafka', 'topic' = 'insurance.gold.customer_kpis',
  'properties.bootstrap.servers' = 'broker:29092',
  'key.format' = 'avro-confluent', 'key.avro-confluent.url' = 'http://schema-registry:8081',
  'value.format' = 'avro-confluent', 'value.avro-confluent.url' = 'http://schema-registry:8081'
);

CREATE TABLE gold_income_by_segment (
  `segment_type` STRING, `segment` STRING, `customers` BIGINT, `avg_income` DOUBLE,
  PRIMARY KEY (`segment_type`, `segment`) NOT ENFORCED
) WITH (
  'connector' = 'upsert-kafka', 'topic' = 'insurance.gold.income_by_segment',
  'properties.bootstrap.servers' = 'broker:29092',
  'key.format' = 'avro-confluent', 'key.avro-confluent.url' = 'http://schema-registry:8081',
  'value.format' = 'avro-confluent', 'value.avro-confluent.url' = 'http://schema-registry:8081'
);

CREATE TABLE gold_customers_per_minute (
  `source_system` STRING, `window_start` BIGINT, `new_customers` BIGINT, `avg_age` DOUBLE, `avg_income` DOUBLE, `total_income` DOUBLE,
  PRIMARY KEY (`source_system`, `window_start`) NOT ENFORCED
) WITH (
  'connector' = 'upsert-kafka', 'topic' = 'insurance.gold.customers_per_minute',
  'properties.bootstrap.servers' = 'broker:29092',
  'key.format' = 'avro-confluent', 'key.avro-confluent.url' = 'http://schema-registry:8081',
  'value.format' = 'avro-confluent', 'value.avro-confluent.url' = 'http://schema-registry:8081'
);

-- Read side of silver customers (the same topic as the sink above), used by the policy join and the gold aggregates.
CREATE TABLE silver_customers_src (
  `source_system` STRING, `cust_id` BIGINT, `email_domain` STRING, `marital_status` STRING, `date_of_birth` DATE,
  `age` INT, `annual_income` DOUBLE, `change_type` STRING, `changed_at` BIGINT, `locale` STRING,
  PRIMARY KEY (`source_system`, `cust_id`) NOT ENFORCED
) WITH (
  'connector' = 'upsert-kafka', 'topic' = 'insurance.silver.customers',
  'properties.bootstrap.servers' = 'broker:29092', 'properties.group.id' = 'flink-silver-customers-src',
  'key.format' = 'avro-confluent', 'key.avro-confluent.url' = 'http://schema-registry:8081',
  'value.format' = 'avro-confluent', 'value.avro-confluent.url' = 'http://schema-registry:8081'
);
