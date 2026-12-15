-- One normalised shape per customer source: cust_id, email, marital, dob, age, income, change_type, ts (ms), locale.
-- The four rules (e-mail present and valid, marital status present, age 18..90) are evaluated from the real columns, never from the generator's own governance column.

-- PostgreSQL through Debezium, as a changelog: a customer who stops passing the rules is removed from silver again.
CREATE TEMPORARY VIEW pg_customers AS
SELECT cust_id, email_address AS email, marital_status AS marital,
       CAST(TIMESTAMPADD(DAY, date_of_birth, TIMESTAMP '1970-01-01 00:00:00') AS DATE) AS dob,
       annual_income AS income, 'UPSERT' AS change_type,
       UNIX_TIMESTAMP(REPLACE(SUBSTRING(updated_at FROM 1 FOR 19), 'T', ' ')) * 1000 AS ts,
       LOWER(SPLIT_INDEX(locale, '_', 0)) AS locale
FROM bronze_customers_cdc;

-- The same customers as an append-only stream of after-images: input of the violations audit trail.
CREATE TEMPORARY VIEW pg_customer_events AS
SELECT `after`.cust_id AS cust_id, `after`.email_address AS email, `after`.marital_status AS marital,
       CAST(TIMESTAMPADD(DAY, `after`.date_of_birth, TIMESTAMP '1970-01-01 00:00:00') AS DATE) AS dob,
       UNIX_TIMESTAMP(REPLACE(SUBSTRING(`after`.updated_at FROM 1 FOR 19), 'T', ' ')) * 1000 AS ts
FROM bronze_customers_raw
WHERE `op` IN ('c', 'u', 'r') AND `after` IS NOT NULL;

-- Customers the generator sent directly to Kafka. ts is the Kafka record time (not the time Flink reads it),
-- so a resubmit puts every customer into the same minute again.
CREATE TEMPORARY VIEW kafka_customers AS
SELECT CAST(`CustID` AS BIGINT) AS cust_id, `EmailAddress` AS email, `MaritalStatus` AS marital,
       CAST(`DateOfBirth` AS DATE) AS dob, `AnnualIncome` AS income, 'INSERT' AS change_type,
       UNIX_TIMESTAMP(CAST(`record_time` AS STRING)) * 1000 AS ts, LOWER(SPLIT_INDEX(`Locale`, '_', 0)) AS locale
FROM bronze_customers_direct;
