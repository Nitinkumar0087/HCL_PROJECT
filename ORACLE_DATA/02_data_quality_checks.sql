-- =====================================================================
-- 02_data_quality_checks.sql  -  every query should return 0 rows / 0
-- Run AFTER 01b_load_data.sql
-- =====================================================================

-- DQ1  NULLs in mandatory columns
SELECT COUNT(*) AS null_rows
FROM   fact_sales
WHERE  transaction_id IS NULL OR customer_id IS NULL OR product_id IS NULL
   OR  location_id IS NULL OR date_id IS NULL OR sales IS NULL
   OR  quantity IS NULL OR cost IS NULL OR profit IS NULL;

-- DQ2  Duplicate primary key / duplicate rows
SELECT transaction_id, COUNT(*) AS cnt FROM fact_sales GROUP BY transaction_id HAVING COUNT(*) > 1;

SELECT customer_id, product_id, date_id, quantity, unit_price, discount, sales, profit, COUNT(*) AS cnt
FROM   fact_sales
GROUP  BY customer_id, product_id, date_id, quantity, unit_price, discount, sales, profit
HAVING COUNT(*) > 1;

-- DQ3  Zero / negative amounts and broken profit arithmetic
SELECT COUNT(*) AS bad_amount_rows
FROM   fact_sales
WHERE  sales <= 0 OR quantity <= 0 OR unit_price <= 0 OR cost <= 0 OR profit <= 0;

SELECT COUNT(*) AS profit_mismatch_rows
FROM   fact_sales
WHERE  ABS(sales - cost - profit) > 0.05;

-- DQ4  Discount outside 0..0.5
SELECT COUNT(*) AS bad_discount_rows FROM fact_sales WHERE discount < 0 OR discount > 0.5;

-- DQ5  Delivery date before order date
SELECT COUNT(*) AS bad_date_rows
FROM   fact_sales f
JOIN   dim_date od ON od.date_id = f.date_id
WHERE  f.delivery_date < od.full_date;

-- DQ6  Orphan foreign keys (fact rows with no matching dimension row)
SELECT COUNT(*) AS orphan_rows
FROM   fact_sales f
LEFT   JOIN dim_customer c ON c.customer_id = f.customer_id
LEFT   JOIN dim_product  p ON p.product_id  = f.product_id
LEFT   JOIN dim_location l ON l.location_id = f.location_id
LEFT   JOIN dim_date     d ON d.date_id     = f.date_id
WHERE  c.customer_id IS NULL OR p.product_id IS NULL OR l.location_id IS NULL OR d.date_id IS NULL;

-- DQ7  Region values (format check) - should list exactly 4: East, North, South, West
SELECT region, COUNT(*) AS rows_cnt FROM dim_location GROUP BY region ORDER BY region;

-- DQ8  Category-type columns hold only the expected values (each query must return 0)
SELECT COUNT(*) AS bad_gender   FROM dim_customer WHERE gender NOT IN ('Male','Female');
SELECT COUNT(*) AS bad_segment  FROM fact_sales   WHERE customer_segment NOT IN ('Consumer','Corporate','Home Office');
SELECT COUNT(*) AS bad_returned FROM fact_sales   WHERE returned NOT IN ('Yes','No');

-- DQ9  Customer age outside 18..100 (NULL is allowed)
SELECT COUNT(*) AS bad_age FROM dim_customer WHERE age < 18 OR age > 100;

-- DQ10 Order dates inside the study period 2023-01-01 .. 2024-12-31 (must return 0)
SELECT COUNT(*) AS dates_outside_period
FROM   fact_sales f JOIN dim_date d ON d.date_id = f.date_id
WHERE  d.full_date < DATE '2023-01-01' OR d.full_date > DATE '2024-12-31';

-- DQ11 Row counts per table (expected: 25 / 48 / 1576 / 731 / 7000)
SELECT 'DIM_PRODUCT' AS tbl, COUNT(*) AS n FROM dim_product  UNION ALL
SELECT 'DIM_LOCATION',       COUNT(*)      FROM dim_location UNION ALL
SELECT 'DIM_CUSTOMER',       COUNT(*)      FROM dim_customer UNION ALL
SELECT 'DIM_DATE',           COUNT(*)      FROM dim_date     UNION ALL
SELECT 'FACT_SALES',         COUNT(*)      FROM fact_sales;
