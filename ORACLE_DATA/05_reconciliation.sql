-- =====================================================================
-- 05_reconciliation.sql  -  CSV  vs  Oracle  vs  Power BI
-- Control totals come from data/clean/sales_clean.csv (python/clean_sales_data.py)
-- Result: every STATUS column must say PASS
-- =====================================================================
WITH expected AS (
  SELECT 7000 AS exp_rows, 76731189.27 AS exp_sales, 25127882.66 AS exp_profit, 21068 AS exp_qty FROM dual
),
actual AS (
  SELECT COUNT(*) AS act_rows, ROUND(SUM(sales), 2) AS act_sales,
         ROUND(SUM(profit), 2) AS act_profit, SUM(quantity) AS act_qty
  FROM   fact_sales
)
SELECT 'Row count'     AS check_name, e.exp_rows   AS csv_value, a.act_rows   AS oracle_value,
       CASE WHEN e.exp_rows   = a.act_rows   THEN 'PASS' ELSE 'FAIL' END AS status FROM expected e, actual a
UNION ALL
SELECT 'Total sales',  e.exp_sales,  a.act_sales,
       CASE WHEN ABS(e.exp_sales  - a.act_sales)  < 0.01 THEN 'PASS' ELSE 'FAIL' END FROM expected e, actual a
UNION ALL
SELECT 'Total profit', e.exp_profit, a.act_profit,
       CASE WHEN ABS(e.exp_profit - a.act_profit) < 0.01 THEN 'PASS' ELSE 'FAIL' END FROM expected e, actual a
UNION ALL
SELECT 'Total quantity', e.exp_qty,  a.act_qty,
       CASE WHEN e.exp_qty = a.act_qty THEN 'PASS' ELSE 'FAIL' END FROM expected e, actual a;

-- Region-wise sales: compare each line with the Power BI matrix (Region slicer = All)
--   East 20,018,192.35 | North 18,063,891.81 | South 18,890,109.55 | West 19,758,995.56
SELECT l.region, ROUND(SUM(f.sales), 2) AS oracle_sales
FROM   fact_sales f JOIN dim_location l ON l.location_id = f.location_id
GROUP  BY l.region ORDER BY l.region;

-- Year-wise sales (Power BI year slicer check)
--   2023 38,655,639.29 | 2024 38,075,549.98
SELECT d.cal_year, ROUND(SUM(f.sales), 2) AS oracle_sales
FROM   fact_sales f JOIN dim_date d ON d.date_id = f.date_id
GROUP  BY d.cal_year ORDER BY d.cal_year;

-- Flat view must give the same total as the fact table (no join fan-out)
SELECT (SELECT ROUND(SUM(sales),2) FROM fact_sales)      AS fact_total,
       (SELECT ROUND(SUM(sales),2) FROM vw_sales_detail) AS view_total,
       CASE WHEN (SELECT ROUND(SUM(sales),2) FROM fact_sales)
                 = (SELECT ROUND(SUM(sales),2) FROM vw_sales_detail) THEN 'PASS' ELSE 'FAIL' END AS status
FROM dual;
