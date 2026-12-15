-- One row per violated rule per change event (append only audit trail), for both customer sources.
INSERT INTO silver_violations
SELECT 'customer', 'postgres', cust_id, rule, detail, ts FROM (
  SELECT cust_id, ts, 'missingmail' AS rule, 'e-mail is missing' AS detail FROM pg_customer_events WHERE email IS NULL
  UNION ALL
  SELECT cust_id, ts, 'wrongmail', 'e-mail without valid domain' FROM pg_customer_events
    WHERE email IS NOT NULL AND NOT REGEXP(email, '^[^@ ]+@[^@ ]+\.[^@ ]+$')
  UNION ALL
  SELECT cust_id, ts, 'missingmarital', 'marital status is missing' FROM pg_customer_events WHERE marital IS NULL
  UNION ALL
  SELECT cust_id, ts, 'outofrangeage', CONCAT('age ', CAST(TIMESTAMPDIFF(YEAR, dob, CURRENT_DATE) AS STRING), ' outside 18..90')
    FROM pg_customer_events WHERE TIMESTAMPDIFF(YEAR, dob, CURRENT_DATE) NOT BETWEEN 18 AND 90
) AS v;

INSERT INTO silver_violations
SELECT 'customer', 'kafka', cust_id, rule, detail, ts FROM (
  SELECT cust_id, ts, 'missingmail' AS rule, 'e-mail is missing' AS detail FROM kafka_customers WHERE email IS NULL
  UNION ALL
  SELECT cust_id, ts, 'wrongmail', 'e-mail without valid domain' FROM kafka_customers
    WHERE email IS NOT NULL AND NOT REGEXP(email, '^[^@ ]+@[^@ ]+\.[^@ ]+$')
  UNION ALL
  SELECT cust_id, ts, 'missingmarital', 'marital status is missing' FROM kafka_customers WHERE marital IS NULL
  UNION ALL
  SELECT cust_id, ts, 'outofrangeage', CONCAT('age ', CAST(TIMESTAMPDIFF(YEAR, dob, CURRENT_DATE) AS STRING), ' outside 18..90')
    FROM kafka_customers WHERE TIMESTAMPDIFF(YEAR, dob, CURRENT_DATE) NOT BETWEEN 18 AND 90
) AS v;
