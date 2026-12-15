# Dashboard guide

## Page 1 – Promotion Overview

KPI cards: Total Discount Given, Promotion Usage %, Average Discount %, Distinct Promotions Used, and Top Sub-Category by Discount.

Slicers: Calendar date, product sub-category, merchant location and promotion flag.

## Page 2 – Discount & Margin Analytics

- Horizontal bar chart: average discount percentage by sub-category, sorted descending.
- Scatter chart: average discount percentage vs. average sale amount, bubble size = transaction count, category = sub-category.
- Promotion summary table: promotion ID, transaction count, total discount, average sale amount and promotion rank; exclude no-promotion rows.
- Clustered bar chart: transaction count by sub-category split by promotion flag.
- Drill-through destination by sub-category.

## Page 3 – Trends & Distribution

- Line chart: monthly promotional transaction count with average reference line.
- Matrix heatmap: total discount by merchant location and promotion flag.
- Donut chart: transaction-row split between promotion applied and no promotion.
- Stacked bar chart: total discount by sub-category, segmented by merchant location.
- Bookmarks: all transactions and promoted-only views.

## Before publishing

Add report screenshots to `screenshots/` and confirm that labels, visual filters, slicers, drill-through and bookmark behaviour have been tested in the final PBIX.
