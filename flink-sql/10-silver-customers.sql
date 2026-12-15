-- Silver customers: only rows that pass all four rules, from PostgreSQL (CDC) and from the direct Kafka feed.
-- No names, e-mail, phone or address are kept: only email_domain, age, income.
-- This file is a fragment of the statement set that `bin/demo flink` assembles (INSERTs are in files 10 to 29).
INSERT INTO silver_customers
SELECT 'postgres', cust_id, SUBSTRING(email FROM POSITION('@' IN email) + 1), marital, dob, age, income, change_type, ts, locale
FROM (SELECT *, TIMESTAMPDIFF(YEAR, dob, CURRENT_DATE) AS age FROM pg_customers) AS c
WHERE REGEXP(email, '^[^@ ]+@[^@ ]+\.[^@ ]+$') AND marital IS NOT NULL AND age BETWEEN 18 AND 90;

INSERT INTO silver_customers
SELECT 'kafka', cust_id, SUBSTRING(email FROM POSITION('@' IN email) + 1), marital, dob, age, income, change_type, ts, locale
FROM (SELECT *, TIMESTAMPDIFF(YEAR, dob, CURRENT_DATE) AS age FROM kafka_customers) AS c
WHERE REGEXP(email, '^[^@ ]+@[^@ ]+\.[^@ ]+$') AND marital IS NOT NULL AND age BETWEEN 18 AND 90;
