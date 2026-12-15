-- =====================================================================
-- 03_kpi_queries.sql  -  KPI cards, GROUP BY aggregations, joins
-- =====================================================================

-- K1  Headline KPI cards (these must equal the Power BI cards)
SELECT COUNT(*)                                  AS order_lines,
       COUNT(DISTINCT transaction_id)            AS total_orders,
       COUNT(DISTINCT customer_id)               AS total_customers,
       ROUND(SUM(sales), 2)                      AS total_sales,
       ROUND(SUM(profit), 2)                     AS total_profit,
       ROUND(SUM(profit) / SUM(sales) * 100, 2)  AS profit_margin_pct,
       SUM(quantity)                             AS total_quantity,
       ROUND(SUM(sales) / COUNT(DISTINCT transaction_id), 2) AS avg_order_value,
       ROUND(SUM(CASE WHEN returned = 'Yes' THEN 1 ELSE 0 END) / COUNT(*) * 100, 2) AS return_rate_pct,
       ROUND(AVG(customer_rating), 2)            AS avg_rating
FROM   fact_sales;

-- K2  Sales & profit by REGION  (join + GROUP BY)
SELECT l.region,
       COUNT(DISTINCT f.transaction_id)             AS orders,
       ROUND(SUM(f.sales), 2)                       AS sales,
       ROUND(SUM(f.profit), 2)                      AS profit,
       ROUND(SUM(f.profit) / SUM(f.sales) * 100, 2) AS margin_pct
FROM   fact_sales f
JOIN   dim_location l ON l.location_id = f.location_id
GROUP  BY l.region
ORDER  BY sales DESC;

-- K3  Yearly trend
SELECT d.cal_year, ROUND(SUM(f.sales), 2) AS sales, ROUND(SUM(f.profit), 2) AS profit
FROM   fact_sales f JOIN dim_date d ON d.date_id = f.date_id
GROUP  BY d.cal_year ORDER BY d.cal_year;

-- K4  Category -> Product performance
SELECT p.category, p.product_name,
       ROUND(SUM(f.sales), 2) AS sales, ROUND(SUM(f.profit), 2) AS profit,
       ROUND(SUM(f.profit) / SUM(f.sales) * 100, 2) AS margin_pct
FROM   fact_sales f JOIN dim_product p ON p.product_id = f.product_id
GROUP  BY p.category, p.product_name
ORDER  BY p.category, sales DESC;

-- K5  Customer segment performance
SELECT f.customer_segment, COUNT(DISTINCT f.customer_id) AS customers,
       ROUND(SUM(f.sales), 2) AS sales, ROUND(SUM(f.profit), 2) AS profit
FROM   fact_sales f
GROUP  BY f.customer_segment ORDER BY sales DESC;

-- K6  Discount impact on sales, profit and basket size (business insight)
SELECT CASE WHEN discount <= 0.10 THEN '0-10%'
            WHEN discount <= 0.20 THEN '10-20%'
            WHEN discount <= 0.30 THEN '20-30%'
            ELSE '30-50%' END AS discount_band,
       COUNT(*)                                  AS order_lines,
       ROUND(SUM(sales), 2)                      AS sales,
       ROUND(SUM(profit), 2)                     AS profit,
       ROUND(SUM(profit) / SUM(sales) * 100, 2)  AS margin_pct,
       ROUND(AVG(quantity), 2)                   AS avg_qty_per_line
FROM   fact_sales
GROUP  BY CASE WHEN discount <= 0.10 THEN '0-10%'
               WHEN discount <= 0.20 THEN '10-20%'
               WHEN discount <= 0.30 THEN '20-30%'
               ELSE '30-50%' END
ORDER  BY MIN(discount);

-- K7  Region x Year subtotal using ROLLUP (grand totals included)
SELECT l.region, d.cal_year, ROUND(SUM(f.sales), 2) AS sales
FROM   fact_sales f
JOIN   dim_location l ON l.location_id = f.location_id
JOIN   dim_date d     ON d.date_id     = f.date_id
GROUP  BY ROLLUP (l.region, d.cal_year)
ORDER  BY l.region, d.cal_year;

-- K8  States with sales above the average state (HAVING + subquery)
SELECT l.state, ROUND(SUM(f.sales), 2) AS sales, ROUND(SUM(f.profit), 2) AS profit
FROM   fact_sales f JOIN dim_location l ON l.location_id = f.location_id
GROUP  BY l.state
HAVING SUM(f.sales) > (SELECT AVG(st.s)
                       FROM  (SELECT SUM(f2.sales) AS s
                              FROM   fact_sales f2 JOIN dim_location l2 ON l2.location_id = f2.location_id
                              GROUP  BY l2.state) st)
ORDER  BY sales DESC;

-- K9  Delivery mode vs average delivery days and rating
SELECT delivery_mode, ROUND(AVG(delivery_days), 2) AS avg_delivery_days,
       ROUND(AVG(customer_rating), 2) AS avg_rating, COUNT(*) AS lines_cnt
FROM   fact_sales
GROUP  BY delivery_mode ORDER BY avg_delivery_days;

-- K10 Return rate by category
SELECT p.category, COUNT(*) AS order_lines,
       SUM(CASE WHEN f.returned = 'Yes' THEN 1 ELSE 0 END) AS returned_lines,
       ROUND(SUM(CASE WHEN f.returned = 'Yes' THEN 1 ELSE 0 END) / COUNT(*) * 100, 2) AS return_rate_pct
FROM   fact_sales f JOIN dim_product p ON p.product_id = f.product_id
GROUP  BY p.category ORDER BY return_rate_pct DESC;

-- K11 Sales by payment method
SELECT payment_method, COUNT(*) AS order_lines, ROUND(SUM(sales), 2) AS sales
FROM   fact_sales GROUP BY payment_method ORDER BY sales DESC;
