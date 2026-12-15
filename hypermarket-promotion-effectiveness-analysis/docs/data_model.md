# Data model and analytical logic

## Tables

- `Customer`: customer attributes and first/last transaction dates.
- `Product`: product sub-category, merchant location and product cost.
- `Transactions`: transaction-level sales, quantity, date and promotion identifier.
- `Calendar`: Power BI date dimension generated with `CALENDARAUTO()` and related to `Transactions[Order_Date]`.

## Relationships

| One side | Many side | Join field | Cardinality |
|---|---|---|---|
| Customer | Transactions | `Customer_ID` | 1:* |
| Product | Transactions | Composite `ProductMerchantKey` = Product ID + Merchant ID | 1:* |
| Calendar | Transactions | `Calendar[Date]` → `Transactions[Order_Date]` | 1:* |

Use single-direction filtering from each dimension into `Transactions`. The composite Product-Merchant key preserves the two-column join rule in the source brief.

## Measures used in the report

- Total Transactions
- Total Sales
- Total Discount
- Average Sale Amount
- Total Profit
- Average Discount Percentage
- Average Profit Margin Percentage
- Promoted Transactions
- No-Promotion Transactions
- Promotion Usage Percentage
- Distinct Promotions Used
- Promotion Rank
- Top Sub-Category by Discount
- Previous Month Promotional Transactions
- Month-over-Month Promotional Transaction Growth
- Average Monthly Promotional Transactions

## Calculation grain

Unless a query or measure explicitly specifies otherwise, transaction counts and averages are calculated at transaction-row / line-item level. This is important because a single order can contain multiple product lines.
