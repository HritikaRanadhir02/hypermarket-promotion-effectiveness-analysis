# Retail Promotion & Discount Effectiveness Analysis

A retail analytics case study using **MySQL** and **Power BI** to evaluate promotion usage, discount exposure, sales patterns and profit margins across a hypermarket business.

## Business context

The pricing and marketing teams of a hypermarket need to understand whether promotional activity is contributing meaningful sales activity while controlling the discounts given away. The analysis focuses on discount exposure by product sub-category, promotion usage over time, location-level promotion patterns and the relationship between promotion usage and profit margin.

## Project objectives

- Measure average and total discounts across product sub-categories.
- Identify sub-categories with above-average discounting.
- Quantify the share of transaction lines associated with promotions.
- Compare promotion performance using average sale amount and discount contribution.
- Track monthly promotional transaction activity and cumulative discount amounts.
- Examine promotion usage across merchant locations and weekly periods.
- Compare average profit margins for promoted and non-promoted transaction lines.
- Present the analysis through interactive Power BI dashboards.

## Tools and techniques

- **MySQL 8.0+** – data validation, joins, aggregations, CTEs, window functions, ranking and time-based analysis.
- **Power BI Desktop** – data modelling, report development and interactive visualisation.
- **DAX** – KPI measures, discount and profit-margin calculations, promotion usage and month-over-month analysis.
- **Power Query** – data type correction, date preparation and column standardisation.

## Dataset and model

The case study is based on three relational tables:

| Table | Role | Main fields |
|---|---|---|
| `Customer` | Customer dimension | `Customer_ID`, `Gender`, `FTD`, `LTD`, customer value and loyalty points |
| `Product` | Product / merchant dimension | `Product_Id`, `Merchant_id`, `Merchant_Location`, `Sub_category_name`, `Cost_price` |
| `Transactions` | Transaction fact | `Customer_ID`, `Order_id`, `Product_id`, `Merchant_id`, `Order_Date`, sales, quantity and promotion ID |

The Power BI model uses `Transactions` as the fact table with `Customer`, `Product` and `Calendar` as dimensions. The Product-to-Transactions relationship is based on a composite key built from **Product ID + Merchant ID**, matching the source case study's join logic.

> **Data availability:** The case brief describes transaction activity primarily from 1 January 2012 to 31 March 2013 and notes that a small number of records from 29–31 December 2011 may also be present. The supplied raw data files are not included in this public repository. Add them locally when reproducing the analysis; do not commit customer-level or transaction-level data unless you have permission to publish it.

## SQL analysis

The SQL script in [`sql/hypermarket_promotion_effectiveness.sql`](sql/hypermarket_promotion_effectiveness.sql) contains the ten business analyses:

1. Average discount percentage by product sub-category.
2. Sub-categories with above-average discount percentage.
3. Percentage of transaction rows with a promotion applied.
4. Sub-categories ranked by total discount amount.
5. Average sale amount by promotion, with ranking.
6. Month-over-month change in promotional transaction count.
7. Top promotion by total discount for each month.
8. Monthly discount amount and cumulative running total.
9. Weekly promotional transaction count for the five highest-usage merchant locations.
10. Average profit margin for promoted versus non-promoted transaction rows.

The queries use MySQL 8.0+ features, including CTEs, recursive CTEs, `LAG()`, `RANK()` and `YEARWEEK()` with ISO week mode.

## Power BI dashboards

The Power BI report is organised into three pages:

### 1. Promotion Overview

- Total discount given
- Percentage of transactions with promotion
- Average discount percentage
- Distinct promotions used
- Top sub-category by total discount
- Slicers for date, sub-category, merchant location and promotion flag

### 2. Discount & Margin Analytics

- Average discount percentage by sub-category
- Scatter analysis of average discount percentage against average sale amount, with transaction count as bubble size
- Promotion summary table with transaction count, total discount, average sale amount and rank
- Transaction count by sub-category split by promotion flag

### 3. Trends & Distribution

- Monthly promotional transaction trend with an average reference line
- Discount heatmap by merchant location and promotion flag
- Promotion-applied versus no-promotion transaction split
- Discount distribution by sub-category and merchant location
- Bookmarks for all transactions and promoted-only views

Add the completed `.pbix` file to the [`powerbi/`](powerbi/) folder and dashboard screenshots to [`screenshots/`](screenshots/) before publishing the final repository.

## Key analytical definitions

The calculations follow the case-study definitions:

- **Discount amount** = `(Sale_price × Quantity) − Sale_amount`
- **Discount percentage** = `Discount amount ÷ (Sale_price × Quantity) × 100`
- **Profit** = `Sale_amount − (Cost_price × Quantity)`
- **Profit margin percentage** = `Profit ÷ Sale_amount × 100`
- **Promotion usage percentage** = `Promoted transaction rows ÷ Total transaction rows × 100`

Zero denominators are handled with `NULLIF()` in SQL and `DIVIDE()` / filtering in DAX. Transaction counts in this project refer to transaction rows (line items), not distinct order IDs, unless explicitly stated otherwise.

## Data quality notes

- Date fields are converted to proper date values before time-based analysis.
- Product and transaction records are joined using both `Product_Id` and `Merchant_id` to avoid incorrect matches across merchants.
- The case brief and data dictionary show different no-promotion sentinel values (`999999999` and `99999`). The SQL script treats both as no-promotion markers. Confirm the value(s) present in the raw source data before using the analysis in another environment.
- Zero `Sale_amount` and `Sale_price` records are retained; percentage calculations guard against division by zero rather than silently deleting those rows.
- The location spelling `Gaziabad` may be standardised to `Ghaziabad` consistently across the model if required.

## How to reproduce

1. Load the three source tables (`Customer`, `Product`, `Transactions`) into MySQL Workbench.
2. Check the source column names, date formats and no-promotion marker values against the data-quality notes above.
3. Apply only the relevant optional preparation statements at the top of the SQL script; do not run date-conversion statements if the source columns are already proper dates.
4. Execute the ten business queries in the SQL file and review the outputs.
5. Open the Power BI file from `powerbi/` (after adding it), refresh the data sources, and update local file paths if prompted.
6. Review the model relationships and slicer behaviour before interpreting the dashboard results.

## Repository structure

```text
hypermarket-promotion-effectiveness-analysis/
├── README.md
├── .gitignore
├── sql/
│   └── hypermarket_promotion_effectiveness.sql
├── powerbi/
│   └── README.md
├── docs/
│   ├── data_model.md
│   └── dashboard_guide.md
├── screenshots/
│   └── README.md
└── data/
    └── raw/        # local source files; not committed
```

## Notes

This is a portfolio case study based on a supplied assessment brief. The repository contains the analysis logic and documentation; numerical findings should be added only after validating the outputs against the source data. The raw CSV files are intentionally excluded from the public repository.
