# Data-Quality Report

- Raw file: `retail_customer_sales_dataset.csv` - **7,084 rows**, total Sales = **77,519,271.09**
- Clean file: `sales_clean.csv` - **7,000 rows**, total Sales = **76,731,189.27**
- Rows removed: **84** (all were duplicates)
- Sales difference caused by cleaning: 788,081.82 (1.02% - duplicate sales only)

## Cleaning rules applied

| Rule | Issue found | Rows affected | Action taken |
|---|---|---:|---|
| R2 | Order_Date not in yyyy-mm-dd (mixed formats) | 483 | Parsed all 4 formats to one date type (0 unparseable) |
| R2 | Delivery_Date not in yyyy-mm-dd (mixed formats) | 469 | Parsed all 4 formats to one date type |
| R3 | Gender had 8 spellings (FEMALE, f, M ...) | 267 | Standardised to Male / Female |
| R3 | Region had 12 spellings (north, Nort, Sth ...) | 159 | Standardised to North / South / East / West |
| R4 | Exact duplicate rows (after standardising dates/spellings) | 84 | Removed (kept first) |
| R4 | Repeated Transaction_ID with other differences | 0 | Removed (kept first) |
| R5 | Discount missing | 70 | Recovered = 1 - Sales/(Qty x Unit_Price) |
| R5 | Discount impossible (<0 or >50%) | 6 | Recovered with the same formula |
| R6 | Age impossible (<18 or >100, e.g. -12, 999) | 6 | Set to blank (NULL) |
| R6 | Age missing | 140 | Left blank - not used in sales KPIs |
| R7 | Income outliers (> 500,000) | 6 | Kept but flagged (Income_Outlier_Flag) |
| R7 | Income missing | 245 | Left blank - not used in sales KPIs |
| R8 | Delivery date earlier than order date | 15 | Flagged; Delivery_Date and Delivery_Days set to blank |
| R8 | Delivery_Date missing (source blanks) | 105 | Left blank |
| R9 | Customer_Rating missing | 420 | Left blank (average ignores blanks) |
| R9 | Satisfaction_Level missing | 175 | Filled with 'Unknown' |
| R10 | Sales - Cost != Profit | 0 | None found - finance columns are consistent |
| R10 | Zero / negative Sales, Cost, Profit or Unit_Price | 0 | None found |

## Notes on decisions

- Dates were standardised **before** removing duplicates, because many duplicate rows differed only in date format.
- Date formats: `-` numeric dates are MM-DD-YYYY (proved by values like 09-19-2023); `/` dates are DD/MM/YYYY.
- Sales, Cost and Profit were **never changed**, so totals reconcile with the source.
- Added columns: Delivery_Days, Order_Year, Order_Month, Profit_Margin_Pct, Returned_Flag and three flag columns (Discount_Recovered_Flag, Income_Outlier_Flag, Delivery_Date_Error_Flag).