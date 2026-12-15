# Sales Performance Dashboard

**Project S.No. 1 | Domain: Retail and E-commerce**

## Project overview
This project analyses retail transaction data using Python (Pandas), Oracle SQL and Power BI. The objective is to clean the supplied data, organise it into a star schema, calculate sales KPIs and present performance through an interactive dashboard.

## Dataset
- Raw source: `data/raw/retail_customer_sales_dataset.csv`
- Cleaned analysis file: `data/clean/sales_clean.csv`
- Cleaned rows: 7,000; raw rows: 7,084
- Date range: 2023-01-01 to 2024-12-31
- Cleaned total sales: ₹76,731,189.27
- Cleaned total profit: ₹25,127,882.66

Use the cleaned CSV as the common source for Python, Oracle and Power BI reconciliation. Do not overwrite the raw source file.

## Folder structure
- `data/raw/` – original source CSV
- `data/clean/` – cleaned CSV used for analysis
- `python/` – cleaning and star-schema scripts
- `oracle/` – table creation, data loading, quality, KPI, window and reconciliation SQL
- `powerbi/` – DAX measures and dashboard build guide
- `docs/` – KPI definitions, data quality report and business insights
- `diagrams/` – star-schema diagram

## Tools
Python, Pandas, NumPy, Oracle SQL / SQL Developer, Microsoft Power BI Desktop.

## Run order
1. Install dependencies: `pip install pandas numpy`.
2. Run the Python cleaning script from the project root: `python python/clean_sales_data.py`.
3. Run `python python/build_star_schema.py` after the cleaned file is created.
4. In Oracle SQL Developer, run `oracle/01_create_tables.sql` using F5 (Run Script).
5. Run `oracle/01b_load_data.sql` after the tables are created.
6. Run the remaining SQL files in order: data quality checks, KPI queries, window functions and reconciliation.
7. Build the dashboard using `powerbi/PowerBI_Dashboard_Build_Guide.docx` and `powerbi/DAX_Measures.txt`; save the resulting PBIX as `powerbi/Sales_Performance_Dashboard.pbix`.

## Main KPIs
Total Sales, Total Profit, Profit Margin, Total Orders, Total Customers, Average Order Value, Quantity Sold, Return Rate and Average Customer Rating.

## Current baseline from cleaned data
- Total Sales: ₹76,731,189.27
- Total Profit: ₹25,127,882.66
- Profit Margin: 32.75%
- Orders: 7,000
- Customers: 1,576
- Average Order Value: ₹10,961.60
- Return Rate: 12.57%

## Reconciliation
Use the same cleaned dataset in all three tools. Total sales in Oracle and Power BI should match the cleaned CSV within 0.1%. The raw and cleaned totals may differ because duplicate records are removed during cleaning; document this difference rather than mixing raw and cleaned totals.

## Limitations / remaining manual submission actions
A Power BI `.pbix` file and demo video must be created by the student using Power BI Desktop and a screen recorder. This folder provides the measures, layout, dataset and validation targets needed to complete those items. Add the final PBIX, dashboard screenshot, GitHub repository URL and demo video before submission.

## Academic note
Review the scripts, run them on your own system, verify the outputs and be prepared to explain the cleaning rules, SQL joins, KPI formulas and dashboard visuals during evaluation.


## Interactive dashboard
Open `powerbi/Sales_Performance_Dashboard_Professional.html` in Chrome or Edge. This is a standalone interactive HTML dashboard; it is not a native Power BI PBIX file.
