-- =====================================================================
-- 04_window_functions.sql  -  trend, ranking, running totals
-- (these feed the Power BI trend + top-10 charts)
-- =====================================================================

-- W1  Monthly sales: MoM %, YoY %, running total, 3-month moving average
WITH monthly AS (
  SELECT d.year_month, SUM(f.sales) AS sales
  FROM   fact_sales f JOIN dim_date d ON d.date_id = f.date_id
  GROUP  BY d.year_month
)
SELECT year_month,
       ROUND(sales, 2)                                                       AS sales,
       ROUND((sales - LAG(sales)     OVER (ORDER BY year_month))
             / NULLIF(LAG(sales)     OVER (ORDER BY year_month), 0) * 100, 2) AS mom_pct,
       ROUND((sales - LAG(sales, 12) OVER (ORDER BY year_month))
             / NULLIF(LAG(sales, 12) OVER (ORDER BY year_month), 0) * 100, 2) AS yoy_pct,
       ROUND(SUM(sales) OVER (ORDER BY year_month
             ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW), 2)           AS running_total,
       ROUND(AVG(sales) OVER (ORDER BY year_month
             ROWS BETWEEN 2 PRECEDING AND CURRENT ROW), 2)                   AS moving_avg_3m
FROM   monthly
ORDER  BY year_month;

-- W2  Rank regions inside each year (RANK + PARTITION BY)
WITH r AS (
  SELECT d.cal_year, l.region, SUM(f.sales) AS sales
  FROM   fact_sales f
  JOIN   dim_location l ON l.location_id = f.location_id
  JOIN   dim_date d     ON d.date_id     = f.date_id
  GROUP  BY d.cal_year, l.region
)
SELECT cal_year, region, ROUND(sales, 2) AS sales,
       RANK() OVER (PARTITION BY cal_year ORDER BY sales DESC) AS region_rank,
       ROUND(sales / SUM(sales) OVER (PARTITION BY cal_year) * 100, 2) AS share_pct_of_year
FROM   r
ORDER  BY cal_year, region_rank;

-- W3  Top 3 products per region by sales (ROW_NUMBER)
SELECT * FROM (
  SELECT l.region, p.product_name, ROUND(SUM(f.sales), 2) AS sales,
         ROW_NUMBER() OVER (PARTITION BY l.region ORDER BY SUM(f.sales) DESC) AS rn
  FROM   fact_sales f
  JOIN   dim_location l ON l.location_id = f.location_id
  JOIN   dim_product  p ON p.product_id  = f.product_id
  GROUP  BY l.region, p.product_name
)
WHERE rn <= 3
ORDER BY region, rn;

-- W4  Customer quartiles by lifetime sales (NTILE) -> segmentation
WITH cust AS (
  SELECT customer_id, SUM(sales) AS sales FROM fact_sales GROUP BY customer_id
)
SELECT quartile, COUNT(*) AS customers, ROUND(SUM(sales), 2) AS sales,
       ROUND(SUM(sales) / SUM(SUM(sales)) OVER () * 100, 2) AS pct_of_total_sales
FROM  (SELECT customer_id, sales, NTILE(4) OVER (ORDER BY sales DESC) AS quartile FROM cust)
GROUP BY quartile ORDER BY quartile;

-- W5  Pareto: cumulative % of sales by product
WITH s AS (
  SELECT p.product_name, SUM(f.sales) AS sales
  FROM   fact_sales f JOIN dim_product p ON p.product_id = f.product_id
  GROUP  BY p.product_name
)
SELECT product_name, ROUND(sales, 2) AS sales,
       ROUND(SUM(sales) OVER (ORDER BY sales DESC) / SUM(sales) OVER () * 100, 2) AS cum_pct
FROM   s ORDER BY sales DESC;

-- W6  Customer's first and latest order date (FIRST_VALUE / LAST_VALUE)
SELECT DISTINCT customer_id,
       FIRST_VALUE(order_date) OVER (PARTITION BY customer_id ORDER BY order_date
             ROWS BETWEEN UNBOUNDED PRECEDING AND UNBOUNDED FOLLOWING) AS first_order,
       LAST_VALUE(order_date)  OVER (PARTITION BY customer_id ORDER BY order_date
             ROWS BETWEEN UNBOUNDED PRECEDING AND UNBOUNDED FOLLOWING) AS last_order
FROM   vw_sales_detail
ORDER  BY customer_id
FETCH FIRST 10 ROWS ONLY;

-- W7  Best month of each year per region (DENSE_RANK)
WITH m AS (
  SELECT l.region, d.cal_year, d.month_name, SUM(f.sales) AS sales
  FROM   fact_sales f
  JOIN   dim_location l ON l.location_id = f.location_id
  JOIN   dim_date d     ON d.date_id     = f.date_id
  GROUP  BY l.region, d.cal_year, d.month_name
)
SELECT * FROM (
  SELECT region, cal_year, month_name, ROUND(sales, 2) AS sales,
         DENSE_RANK() OVER (PARTITION BY region, cal_year ORDER BY sales DESC) AS rnk
  FROM m
) WHERE rnk = 1 ORDER BY region, cal_year;

-- W8  TOP 10 PRODUCTS by sales (RANK) - this is the project's acceptance test
SELECT * FROM (
  SELECT p.product_name, p.category,
         ROUND(SUM(f.sales), 2)  AS sales,
         ROUND(SUM(f.profit), 2) AS profit,
         RANK() OVER (ORDER BY SUM(f.sales) DESC) AS sales_rank
  FROM   fact_sales f JOIN dim_product p ON p.product_id = f.product_id
  GROUP  BY p.product_name, p.category
)
WHERE sales_rank <= 10
ORDER BY sales_rank;

-- W9  Best product inside each category (DENSE_RANK + PARTITION BY)
SELECT * FROM (
  SELECT p.category, p.product_name, ROUND(SUM(f.sales), 2) AS sales,
         DENSE_RANK() OVER (PARTITION BY p.category ORDER BY SUM(f.sales) DESC) AS rank_in_category
  FROM   fact_sales f JOIN dim_product p ON p.product_id = f.product_id
  GROUP  BY p.category, p.product_name
)
WHERE rank_in_category <= 3
ORDER BY category, rank_in_category;
