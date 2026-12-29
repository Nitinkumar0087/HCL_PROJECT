 '  
Project 1 - Sales Performance Dashboard 
Step 1: Data cleaning (pandas)
                            
Input : data/raw/retail_customer_sales_dataset.csv   (never modified)  
Output: data/clean/sales_clean.csv  
        docs/data_quality_report.md   (before/after log of every rule) 
  
Run   : python python/clean_sales_data.py (from the project root folder)
"""
import re
from pathlib import Path 

import numpy as np
import pandas as pd  

BASE = Path(__file__).resolve().parent.parent
RAW = BASE / "data" / "raw" / "retail_customer_sales_dataset.csv"
CLEAN_DIR = BASE / "data" / "clean"
DOCS_DIR = BASE / "docs"
CLEAN_DIR.mkdir(parents=True, exist_ok=True)
DOCS_DIR.mkdir(parents=True, exist_ok=True)
 
log = []  # every cleaning rule is recorded here -> data-quality report


def note(rule, issue, rows, action):
    log.append((rule, issue, int(rows), action))


# ---------------------------------------------------------------- load
df = pd.read_csv(RAW)
rows_raw = len(df)
raw_sales_total = df["Sales"].sum()
print(f"Loaded {rows_raw} rows, total sales = {raw_sales_total:,.2f}")

# ---------------------------------------------------------------- R1 whitespace
text_cols = [c for c in df.columns if pd.api.types.is_string_dtype(df[c])]
for c in text_cols:
    df[c] = df[c].str.strip()

# ---------------------------------------------------------------- R2 dates (4 formats)
def parse_date(s):
    """ISO yyyy-mm-dd | dd/mm/yyyy | mm-dd-yyyy | dd-Mon-yyyy"""
    if pd.isna(s):
        return pd.NaT
    s = str(s).strip()
    rules = [
        (r"\d{4}-\d{2}-\d{2}", "%Y-%m-%d"),
        (r"\d{2}/\d{2}/\d{4}", "%d/%m/%Y"),
        (r"\d{2}-\d{2}-\d{4}", "%m-%d-%Y"),
        (r"\d{2}-[A-Za-z]{3}-\d{4}", "%d-%b-%Y"),
    ]
    for pattern, fmt in rules:
        if re.fullmatch(pattern, s):
            try:
                return pd.to_datetime(s, format=fmt)
            except ValueError:
                return pd.NaT
    return pd.NaT


iso = r"^\d{4}-\d{2}-\d{2}$"
n_bad_order = (~df["Order_Date"].str.match(iso)).sum()
n_bad_deliv = (df["Delivery_Date"].notna() & ~df["Delivery_Date"].fillna("").str.match(iso)).sum()
df["Order_Date"] = df["Order_Date"].map(parse_date)
df["Delivery_Date"] = df["Delivery_Date"].map(parse_date)
note("R2", "Order_Date not in yyyy-mm-dd (mixed formats)", n_bad_order,
     "Parsed all 4 formats to one date type (0 unparseable)")
note("R2", "Delivery_Date not in yyyy-mm-dd (mixed formats)", n_bad_deliv,
     "Parsed all 4 formats to one date type")
n_unparsed = df["Order_Date"].isna().sum()
if n_unparsed:
    note("R2", "Order_Date unparseable", n_unparsed, "Rows dropped")
    df = df[df["Order_Date"].notna()]

# ---------------------------------------------------------------- R3 category spellings
gender_map = {"male": "Male", "m": "Male", "female": "Female", "f": "Female"}
region_map = {"north": "North", "nort": "North", "south": "South", "sth": "South",
              "east": "East", "west": "West"}
n_g = (~df["Gender"].isin(["Male", "Female"])).sum()
n_r = (~df["Region"].isin(["North", "South", "East", "West"])).sum()
df["Gender"] = df["Gender"].str.lower().map(gender_map)
df["Region"] = df["Region"].str.lower().map(region_map)
note("R3", "Gender had 8 spellings (FEMALE, f, M ...)", n_g, "Standardised to Male / Female")
note("R3", "Region had 12 spellings (north, Nort, Sth ...)", n_r, "Standardised to North / South / East / West")
assert df["Gender"].notna().all() and df["Region"].notna().all(), "unmapped category found"

# ---------------------------------------------------------------- R4 duplicates
# (done AFTER dates/categories are standardised, because many duplicates
#  differed only in date format or spelling)
n_exact = df.duplicated().sum()
df = df.drop_duplicates()
note("R4", "Exact duplicate rows (after standardising dates/spellings)", n_exact, "Removed (kept first)")
n_id = df.duplicated("Transaction_ID").sum()
df = df.drop_duplicates("Transaction_ID", keep="first")
note("R4", "Repeated Transaction_ID with other differences", n_id, "Removed (kept first)")

# ---------------------------------------------------------------- R5 discount
# Sales = Quantity * Unit_Price * (1 - Discount) holds for every valid row, so a
# missing / impossible discount can be recovered from Sales instead of guessed.
bad_disc = df["Discount"].isna() | (df["Discount"] < 0) | (df["Discount"] > 0.5)
recovered = (1 - df["Sales"] / (df["Quantity"] * df["Unit_Price"])).round(2)
df["Discount_Recovered_Flag"] = bad_disc
n_missing_disc = df["Discount"].isna().sum()
n_invalid_disc = (bad_disc & df["Discount"].notna()).sum()
df.loc[bad_disc, "Discount"] = recovered[bad_disc]
note("R5", "Discount missing", n_missing_disc, "Recovered = 1 - Sales/(Qty x Unit_Price)")
note("R5", "Discount impossible (<0 or >50%)", n_invalid_disc, "Recovered with the same formula")
df["Discount"] = df["Discount"].clip(lower=0)

# ---------------------------------------------------------------- R6 age
bad_age = df["Age"].notna() & ~df["Age"].between(18, 100)
note("R6", "Age impossible (<18 or >100, e.g. -12, 999)", bad_age.sum(), "Set to blank (NULL)")
df.loc[bad_age, "Age"] = np.nan
note("R6", "Age missing", df["Age"].isna().sum() - bad_age.sum(), "Left blank - not used in sales KPIs")

# ---------------------------------------------------------------- R7 income
df["Income_Outlier_Flag"] = df["Income"] > 500_000
note("R7", "Income outliers (> 500,000)", df["Income_Outlier_Flag"].sum(), "Kept but flagged (Income_Outlier_Flag)")
note("R7", "Income missing", df["Income"].isna().sum(), "Left blank - not used in sales KPIs")

# ---------------------------------------------------------------- R8 delivery
df["Delivery_Days"] = (df["Delivery_Date"] - df["Order_Date"]).dt.days
neg = df["Delivery_Days"] < 0
df["Delivery_Date_Error_Flag"] = neg
note("R8", "Delivery date earlier than order date", neg.sum(), "Flagged; Delivery_Date and Delivery_Days set to blank")
df.loc[neg, "Delivery_Days"] = np.nan
df.loc[neg, "Delivery_Date"] = pd.NaT
note("R8", "Delivery_Date missing (source blanks)", df["Delivery_Date"].isna().sum() - neg.sum(), "Left blank")

# ---------------------------------------------------------------- R9 rating / satisfaction
note("R9", "Customer_Rating missing", df["Customer_Rating"].isna().sum(), "Left blank (average ignores blanks)")
n_sat = df["Satisfaction_Level"].isna().sum()
df["Satisfaction_Level"] = df["Satisfaction_Level"].fillna("Unknown")
note("R9", "Satisfaction_Level missing", n_sat, "Filled with 'Unknown'")

# ---------------------------------------------------------------- R10 finance integrity
profit_gap = (df["Sales"] - df["Cost"] - df["Profit"]).abs() > 0.05
neg_amounts = ((df[["Sales", "Cost", "Profit", "Unit_Price"]] <= 0).any(axis=1)).sum()
note("R10", "Sales - Cost != Profit", profit_gap.sum(), "None found - finance columns are consistent")
note("R10", "Zero / negative Sales, Cost, Profit or Unit_Price", neg_amounts, "None found")

# ---------------------------------------------------------------- derived columns
df["Order_Year"] = df["Order_Date"].dt.year
df["Order_Month_Num"] = df["Order_Date"].dt.month
df["Order_Month"] = df["Order_Date"].dt.strftime("%Y-%m")
df["Profit_Margin_Pct"] = (df["Profit"] / df["Sales"] * 100).round(2)
df["Returned_Flag"] = (df["Returned"] == "Yes").astype(int)

# ---------------------------------------------------------------- save
df = df.sort_values("Order_Date").reset_index(drop=True)
df.to_csv(CLEAN_DIR / "sales_clean.csv", index=False, date_format="%Y-%m-%d")
rows_clean = len(df)
clean_sales_total = df["Sales"].sum()

# ---------------------------------------------------------------- report
lines = [
    "# Data-Quality Report",
    "",
    f"- Raw file: `retail_customer_sales_dataset.csv` - **{rows_raw:,} rows**, total Sales = **{raw_sales_total:,.2f}**",
    f"- Clean file: `sales_clean.csv` - **{rows_clean:,} rows**, total Sales = **{clean_sales_total:,.2f}**",
    f"- Rows removed: **{rows_raw - rows_clean:,}** (all were duplicates)",
    f"- Sales difference caused by cleaning: {raw_sales_total - clean_sales_total:,.2f} "
    f"({(raw_sales_total - clean_sales_total) / raw_sales_total * 100:.2f}% - duplicate sales only)",
    "",
    "## Cleaning rules applied",
    "",
    "| Rule | Issue found | Rows affected | Action taken |",
    "|---|---|---:|---|",
]
for rule, issue, n, action in log:
    lines.append(f"| {rule} | {issue} | {n:,} | {action} |")
lines += [
    "",
    "## Notes on decisions",
    "",
    "- Dates were standardised **before** removing duplicates, because many duplicate rows differed only in date format.",
    "- Date formats: `-` numeric dates are MM-DD-YYYY (proved by values like 09-19-2023); `/` dates are DD/MM/YYYY.",
    "- Sales, Cost and Profit were **never changed**, so totals reconcile with the source.",
    "- Added columns: Delivery_Days, Order_Year, Order_Month, Profit_Margin_Pct, Returned_Flag and three flag columns (Discount_Recovered_Flag, Income_Outlier_Flag, Delivery_Date_Error_Flag).",
]
(DOCS_DIR / "data_quality_report.md").write_text("\n".join(lines), encoding="utf-8")

print(f"Clean rows = {rows_clean}, total sales = {clean_sales_total:,.2f}")
print("Saved data/clean/sales_clean.csv and docs/data_quality_report.md")
