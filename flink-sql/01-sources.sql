-- Bronze: the topics Debezium (insurance.bronze.customers/policies) and the generator (customers_direct) write.
-- OSS Flink has no Kafka catalog, so every table is declared by hand. Debezium envelope = before / after / op / ts_ms.

-- Debezium customers as a plain Avro envelope (append only): used for the violations audit trail.
CREATE TABLE bronze_customers_raw (
  `after` ROW<cust_id BIGINT, email_address STRING, marital_status STRING, date_of_birth INT, annual_income DOUBLE,
              locale STRING, updated_at STRING>,
  `op` STRING,
  `ts_ms` BIGINT
) WITH (
  'connector' = 'kafka', 'topic' = 'insurance.bronze.customers',
  'properties.bootstrap.servers' = 'broker:29092', 'properties.group.id' = 'flink-bronze-customers-raw',
  'scan.startup.mode' = 'earliest-offset',
  'format' = 'avro-confluent', 'avro-confluent.url' = 'http://schema-registry:8081'
);

-- The same topic read as a changelog: inserts, updates and deletes of the PostgreSQL rows.
CREATE TABLE bronze_customers_cdc (
  `cust_id` BIGINT, `email_address` STRING, `marital_status` STRING, `date_of_birth` INT, `annual_income` DOUBLE,
  `locale` STRING, `updated_at` STRING
) WITH (
  'connector' = 'kafka', 'topic' = 'insurance.bronze.customers',
  'properties.bootstrap.servers' = 'broker:29092', 'properties.group.id' = 'flink-bronze-customers-cdc',
  'scan.startup.mode' = 'earliest-offset',
  'format' = 'debezium-avro-confluent', 'debezium-avro-confluent.url' = 'http://schema-registry:8081'
);

CREATE TABLE bronze_policies_cdc (
  `contract_id` BIGINT, `cust_id` BIGINT, `policy_type` STRING, `policy_status` STRING,
  `premium_amount` DOUBLE, `coverage_amount` DOUBLE, `claim_count` INT,
  `policy_start_date` INT, `policy_end_date` INT, `updated_at` STRING
) WITH (
  'connector' = 'kafka', 'topic' = 'insurance.bronze.policies',
  'properties.bootstrap.servers' = 'broker:29092', 'properties.group.id' = 'flink-bronze-policies-cdc',
  'scan.startup.mode' = 'earliest-offset',
  'format' = 'debezium-avro-confluent', 'debezium-avro-confluent.url' = 'http://schema-registry:8081'
);

-- Customers the generator sends straight to Kafka (Avro). Field names are the generator's.
CREATE TABLE bronze_customers_direct (
  `CustID` INT, `EmailAddress` STRING, `MaritalStatus` STRING, `DateOfBirth` STRING, `AnnualIncome` DOUBLE, `Locale` STRING,
  `record_time` TIMESTAMP_LTZ(3) METADATA FROM 'timestamp'   -- the time the producer (generator) wrote the record
) WITH (
  'connector' = 'kafka', 'topic' = 'insurance.bronze.customers_direct',
  'properties.bootstrap.servers' = 'broker:29092', 'properties.group.id' = 'flink-bronze-customers-direct',
  'scan.startup.mode' = 'earliest-offset',
  'format' = 'avro-confluent', 'avro-confluent.url' = 'http://schema-registry:8081'
);
