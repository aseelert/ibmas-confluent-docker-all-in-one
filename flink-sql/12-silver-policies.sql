-- Policies enriched with their customer from silver. Left join: a policy whose customer is not in silver (unknown or rejected)
-- stays visible with customer_clean = false. A delete in PostgreSQL removes the row (tombstone).
INSERT INTO silver_policies_enriched
SELECT p.contract_id, p.cust_id, p.policy_type, p.policy_status, p.premium_amount, p.coverage_amount, p.claim_count,
       CAST(TIMESTAMPADD(DAY, p.policy_start_date, TIMESTAMP '1970-01-01 00:00:00') AS DATE),
       CAST(TIMESTAMPADD(DAY, p.policy_end_date, TIMESTAMP '1970-01-01 00:00:00') AS DATE),
       c.age, c.cust_id IS NOT NULL, 'UPSERT',
       UNIX_TIMESTAMP(REPLACE(SUBSTRING(p.updated_at FROM 1 FOR 19), 'T', ' ')) * 1000
FROM bronze_policies_cdc AS p
LEFT JOIN (SELECT * FROM silver_customers_src WHERE source_system = 'postgres') AS c ON p.cust_id = c.cust_id;
