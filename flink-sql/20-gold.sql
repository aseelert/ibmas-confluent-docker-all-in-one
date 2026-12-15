-- Gold: aggregates from silver (so only correct customers count).
INSERT INTO gold_customer_kpis
SELECT source_system, COUNT(*), AVG(CAST(age AS DOUBLE)), AVG(annual_income), SUM(annual_income), MAX(changed_at)
FROM silver_customers_src
GROUP BY source_system;

INSERT INTO gold_income_by_segment
SELECT segment_type, segment, COUNT(*), AVG(annual_income) FROM (
  SELECT 'marital_status' AS segment_type, marital_status AS segment, annual_income FROM silver_customers_src
  UNION ALL
  SELECT 'age_group', CASE WHEN age < 30 THEN '18-29' WHEN age < 40 THEN '30-39' WHEN age < 50 THEN '40-49'
                           WHEN age < 60 THEN '50-59' WHEN age < 70 THEN '60-69' ELSE '70+' END, annual_income
  FROM silver_customers_src
) AS s
GROUP BY segment_type, segment;

INSERT INTO gold_customers_per_minute
SELECT source_system, CAST(FLOOR(CAST(changed_at AS DOUBLE) / 60000) AS BIGINT) * 60000, COUNT(*),
       AVG(CAST(age AS DOUBLE)), AVG(annual_income), SUM(annual_income)
FROM silver_customers_src
GROUP BY source_system, CAST(FLOOR(CAST(changed_at AS DOUBLE) / 60000) AS BIGINT) * 60000;
