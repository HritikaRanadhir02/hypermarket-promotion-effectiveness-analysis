/*
  Hypermarket Case Study - Set 3: Promotion & Discount Effectiveness
  SQL dialect: MySQL 8.0+

  Assumed final tables/columns:
    Customer(Customer_ID, Gender, FTD, LTD, Customer_Total_value,
             Total_Orders, Points_earned, Points_redeemed)
    Product(Product_Id, Merchant_id, Merchant_Location, Sub_category_name,
            Cost_price, Category_Id)
    Transactions(Customer_ID, Order_id, Merchant_id, Product_id, Order_Date,
                 Sale_amount, Sale_price, Quantity, Promotion_ID)

  Promotion marker note:
    The PDF says 999999999 = no promotion, while the Excel dictionary says
    99999 = no promotion. Both are treated as no-promotion markers below.
    NULL Promotion_ID is also treated as no promotion. Verify with the raw
    data before final submission.

  Counting note:
    Promotion_ID is product/line-level, not order-level. COUNT(*) therefore
    counts transaction rows/lines, not distinct Order_id values.
*/

/* ================================================================
   OPTIONAL PREPARATION - run only if the imported columns match these names
   and the date values are stored as YYYYMMDD integers.
   ================================================================ */

-- Standardize the transaction customer key (dictionary: User_Id;
-- the PDF labels it USER_ID).
-- ALTER TABLE Transactions RENAME COLUMN User_Id TO Customer_ID;

-- Convert Order_time (YYYYMMDD integer) into a proper DATE column.
-- Run these statements only if Order_time is not already a DATE.
-- ALTER TABLE Transactions ADD COLUMN Order_Date DATE;
-- UPDATE Transactions
-- SET Order_Date = STR_TO_DATE(CAST(Order_time AS CHAR), '%Y%m%d')
-- WHERE Order_time IS NOT NULL;
-- After validating Order_Date, drop the raw Order_time column:
-- ALTER TABLE Transactions DROP COLUMN Order_time;

-- Convert Customer FTD and LTD (YYYYMMDD integers) into proper DATE columns.
-- ALTER TABLE Customer
--   ADD COLUMN FTD_Date DATE,
--   ADD COLUMN LTD_Date DATE;
-- UPDATE Customer
-- SET FTD_Date = STR_TO_DATE(CAST(FTD AS CHAR), '%Y%m%d'),
--     LTD_Date = STR_TO_DATE(CAST(LTD AS CHAR), '%Y%m%d')
-- WHERE FTD IS NOT NULL OR LTD IS NOT NULL;
-- Validate the converted dates before dropping the raw columns.
-- ALTER TABLE Customer DROP COLUMN FTD, DROP COLUMN LTD;
-- ALTER TABLE Customer
--   RENAME COLUMN FTD_Date TO FTD,
--   RENAME COLUMN LTD_Date TO LTD;

-- Optional location spelling standardization (raw value in the PDF is Gaziabad).
-- UPDATE Product
-- SET Merchant_Location = 'Ghaziabad'
-- WHERE LOWER(TRIM(Merchant_Location)) = 'gaziabad';

-- Optional indexes. Add the unique Product index only after confirming that
-- the Product_Id + Merchant_id duplicate check returns no rows.
-- CREATE UNIQUE INDEX uq_Product_Product_Merchant
--   ON Product (Product_Id, Merchant_id);
-- CREATE INDEX ix_Transactions_Product_Merchant
--   ON Transactions (Product_id, Merchant_id);
-- CREATE INDEX ix_Transactions_Order_Date
--   ON Transactions (Order_Date);
-- CREATE INDEX ix_Transactions_Promotion_ID
--   ON Transactions (Promotion_ID);


/* ================================================================
   BUSINESS TASK 1
   Average discount percentage for each product sub-category.
   Discount % = ((Sale_price * Quantity) - Sale_amount)
               / (Sale_price * Quantity) * 100
   ================================================================ */
WITH transaction_discount AS (
    SELECT
        p.Sub_category_name,
        100.0 * (
            (t.Sale_price * t.Quantity) - t.Sale_amount
        ) / NULLIF(t.Sale_price * t.Quantity, 0) AS Discount_Pct
    FROM Transactions AS t
    INNER JOIN Product AS p
        ON t.Product_id = p.Product_Id
       AND t.Merchant_id = p.Merchant_id
)
SELECT
    Sub_category_name AS Sub_Category,
    ROUND(AVG(Discount_Pct), 2) AS Avg_Discount_Pct
FROM transaction_discount
GROUP BY Sub_category_name
ORDER BY Avg_Discount_Pct DESC;


/* ================================================================
   BUSINESS TASK 2
   Sub-categories whose average discount % is above the overall average
   of the sub-category averages (unweighted average across sub-categories).
   ================================================================ */
WITH transaction_discount AS (
    SELECT
        p.Sub_category_name,
        100.0 * (
            (t.Sale_price * t.Quantity) - t.Sale_amount
        ) / NULLIF(t.Sale_price * t.Quantity, 0) AS Discount_Pct
    FROM Transactions AS t
    INNER JOIN Product AS p
        ON t.Product_id = p.Product_Id
       AND t.Merchant_id = p.Merchant_id
),
subcategory_avg AS (
    SELECT
        Sub_category_name,
        AVG(Discount_Pct) AS Avg_Discount_Pct
    FROM transaction_discount
    GROUP BY Sub_category_name
),
overall_avg AS (
    SELECT AVG(Avg_Discount_Pct) AS Overall_Avg_Discount_Pct
    FROM subcategory_avg
)
SELECT
    s.Sub_category_name AS Sub_Category,
    ROUND(s.Avg_Discount_Pct, 2) AS Avg_Discount_Pct,
    ROUND(o.Overall_Avg_Discount_Pct, 2) AS Overall_Avg_Discount_Pct
FROM subcategory_avg AS s
CROSS JOIN overall_avg AS o
WHERE s.Avg_Discount_Pct > o.Overall_Avg_Discount_Pct
ORDER BY s.Avg_Discount_Pct DESC;


/* ================================================================
   BUSINESS TASK 3
   Percentage of transaction rows with a promotion applied.
   ================================================================ */
SELECT
    COUNT(*) AS Total_Transactions,
    SUM(
        CASE
            WHEN Promotion_ID IS NOT NULL
             AND Promotion_ID NOT IN (99999, 999999999)
            THEN 1 ELSE 0
        END
    ) AS Promoted_Transactions,
    ROUND(
        100.0 * SUM(
            CASE
                WHEN Promotion_ID IS NOT NULL
                 AND Promotion_ID NOT IN (99999, 999999999)
                THEN 1 ELSE 0
            END
        ) / NULLIF(COUNT(*), 0),
        2
    ) AS Percentage
FROM Transactions;


/* ================================================================
   BUSINESS TASK 4
   Rank sub-categories by total discount amount, highest first.
   Includes all transaction rows, whether Promotion_ID is set or not.
   ================================================================ */
WITH subcategory_discount AS (
    SELECT
        p.Sub_category_name,
        SUM(
            (t.Sale_price * t.Quantity) - t.Sale_amount
        ) AS Total_Discount
    FROM Transactions AS t
    INNER JOIN Product AS p
        ON t.Product_id = p.Product_Id
       AND t.Merchant_id = p.Merchant_id
    GROUP BY p.Sub_category_name
)
SELECT
    Sub_category_name AS Sub_Category,
    ROUND(Total_Discount, 2) AS Total_Discount,
    RANK() OVER (ORDER BY Total_Discount DESC) AS Discount_Rank
FROM subcategory_discount
ORDER BY Discount_Rank, Sub_Category;


/* ================================================================
   BUSINESS TASK 5
   Average sale amount per promotion, excluding no-promotion records.
   Rank 1 represents the highest average sale amount.
   ================================================================ */
WITH promotion_avg AS (
    SELECT
        Promotion_ID,
        AVG(Sale_amount) AS Avg_Sale_Amount
    FROM Transactions
    WHERE Promotion_ID IS NOT NULL
      AND Promotion_ID NOT IN (99999, 999999999)
    GROUP BY Promotion_ID
)
SELECT
    Promotion_ID,
    ROUND(Avg_Sale_Amount, 2) AS Avg_Sale_Amount,
    RANK() OVER (ORDER BY Avg_Sale_Amount DESC) AS Promotion_Rank
FROM promotion_avg
ORDER BY Promotion_Rank, Promotion_ID;


/* ================================================================
   BUSINESS TASK 6
   Month-over-month change in promotional transaction rows.
   MoM_Change is expressed as percentage growth vs. the previous month.
   Calendar months with zero promotional transactions are retained.
   December 2011 is included when present in the transaction data.
   ================================================================ */
WITH RECURSIVE date_bounds AS (
    SELECT
        CAST(DATE_FORMAT(MIN(Order_Date), '%Y-%m-01') AS DATE) AS First_Month,
        CAST(DATE_FORMAT(MAX(Order_Date), '%Y-%m-01') AS DATE) AS Last_Month
    FROM Transactions
    WHERE Order_Date IS NOT NULL
),
month_calendar (Month_Start) AS (
    SELECT First_Month
    FROM date_bounds
    WHERE First_Month IS NOT NULL

    UNION ALL

    SELECT DATE_ADD(mc.Month_Start, INTERVAL 1 MONTH)
    FROM month_calendar AS mc
    INNER JOIN date_bounds AS db
        ON mc.Month_Start < db.Last_Month
),
monthly_promo AS (
    SELECT
        CAST(DATE_FORMAT(Order_Date, '%Y-%m-01') AS DATE) AS Month_Start,
        COUNT(*) AS Promo_Transactions
    FROM Transactions
    WHERE Order_Date IS NOT NULL
      AND Promotion_ID IS NOT NULL
      AND Promotion_ID NOT IN (99999, 999999999)
    GROUP BY CAST(DATE_FORMAT(Order_Date, '%Y-%m-01') AS DATE)
),
monthly_filled AS (
    SELECT
        mc.Month_Start,
        COALESCE(mp.Promo_Transactions, 0) AS Promo_Transactions
    FROM month_calendar AS mc
    LEFT JOIN monthly_promo AS mp
        ON mc.Month_Start = mp.Month_Start
),
monthly_with_previous AS (
    SELECT
        Month_Start,
        Promo_Transactions,
        LAG(Promo_Transactions) OVER (ORDER BY Month_Start)
            AS Prev_Month_Promo_Transactions
    FROM monthly_filled
)
SELECT
    YEAR(Month_Start) AS `Year`,
    MONTH(Month_Start) AS `Month`,
    Promo_Transactions,
    Prev_Month_Promo_Transactions,
    ROUND(
        100.0 * (Promo_Transactions - Prev_Month_Promo_Transactions)
        / NULLIF(Prev_Month_Promo_Transactions, 0),
        2
    ) AS MoM_Change
FROM monthly_with_previous
ORDER BY Month_Start;


/* ================================================================
   BUSINESS TASK 7
   Top promotion(s) by total discount amount in each month.
   RANK() preserves ties; only rank 1 is returned.
   ================================================================ */
WITH monthly_promotion_discount AS (
    SELECT
        YEAR(t.Order_Date) AS `Year`,
        MONTH(t.Order_Date) AS `Month`,
        t.Promotion_ID,
        SUM(
            (t.Sale_price * t.Quantity) - t.Sale_amount
        ) AS Total_Discount
    FROM Transactions AS t
    WHERE t.Order_Date IS NOT NULL
      AND t.Promotion_ID IS NOT NULL
      AND t.Promotion_ID NOT IN (99999, 999999999)
    GROUP BY
        YEAR(t.Order_Date),
        MONTH(t.Order_Date),
        t.Promotion_ID
),
ranked_promotions AS (
    SELECT
        `Year`,
        `Month`,
        Promotion_ID,
        Total_Discount,
        RANK() OVER (
            PARTITION BY `Year`, `Month`
            ORDER BY Total_Discount DESC
        ) AS Monthly_Rank
    FROM monthly_promotion_discount
)
SELECT
    `Year`,
    `Month`,
    Promotion_ID,
    ROUND(Total_Discount, 2) AS Total_Discount,
    Monthly_Rank
FROM ranked_promotions
WHERE Monthly_Rank = 1
ORDER BY `Year`, `Month`, Promotion_ID;


/* ================================================================
   BUSINESS TASK 8
   Monthly discount amount and running total across all transaction rows.
   Calendar months with no transaction rows are retained with zero discount.
   ================================================================ */
WITH RECURSIVE date_bounds AS (
    SELECT
        CAST(DATE_FORMAT(MIN(Order_Date), '%Y-%m-01') AS DATE) AS First_Month,
        CAST(DATE_FORMAT(MAX(Order_Date), '%Y-%m-01') AS DATE) AS Last_Month
    FROM Transactions
    WHERE Order_Date IS NOT NULL
),
month_calendar (Month_Start) AS (
    SELECT First_Month
    FROM date_bounds
    WHERE First_Month IS NOT NULL

    UNION ALL

    SELECT DATE_ADD(mc.Month_Start, INTERVAL 1 MONTH)
    FROM month_calendar AS mc
    INNER JOIN date_bounds AS db
        ON mc.Month_Start < db.Last_Month
),
monthly_discount AS (
    SELECT
        CAST(DATE_FORMAT(Order_Date, '%Y-%m-01') AS DATE) AS Month_Start,
        SUM((Sale_price * Quantity) - Sale_amount) AS Monthly_Discount
    FROM Transactions
    WHERE Order_Date IS NOT NULL
    GROUP BY CAST(DATE_FORMAT(Order_Date, '%Y-%m-01') AS DATE)
),
monthly_filled AS (
    SELECT
        mc.Month_Start,
        COALESCE(md.Monthly_Discount, 0) AS Monthly_Discount
    FROM month_calendar AS mc
    LEFT JOIN monthly_discount AS md
        ON mc.Month_Start = md.Month_Start
)
SELECT
    YEAR(Month_Start) AS `Year`,
    MONTH(Month_Start) AS `Month`,
    ROUND(Monthly_Discount, 2) AS Monthly_Discount,
    ROUND(
        SUM(Monthly_Discount) OVER (
            ORDER BY Month_Start
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ),
        2
    ) AS Running_Total
FROM monthly_filled
ORDER BY Month_Start;


/* ================================================================
   BUSINESS TASK 9
   Weekly promotional transaction count for the top 5 merchant locations.
   MySQL WEEK mode 3 follows ISO-8601 (Monday start; week 1 has 4+ days).
   ISO week-year is returned separately because it can differ from
   YEAR(Order_Date) around New Year.
   ================================================================ */
WITH location_promo_usage AS (
    SELECT
        p.Merchant_Location,
        COUNT(*) AS Total_Promo_Transactions
    FROM Transactions AS t
    INNER JOIN Product AS p
        ON t.Product_id = p.Product_Id
       AND t.Merchant_id = p.Merchant_id
    WHERE t.Promotion_ID IS NOT NULL
      AND t.Promotion_ID NOT IN (99999, 999999999)
    GROUP BY p.Merchant_Location
),
top_5_locations AS (
    SELECT Merchant_Location
    FROM location_promo_usage
    ORDER BY Total_Promo_Transactions DESC, Merchant_Location
    LIMIT 5
)
SELECT
    p.Merchant_Location,
    YEARWEEK(t.Order_Date, 3) DIV 100 AS ISO_Week_Year,
    MOD(YEARWEEK(t.Order_Date, 3), 100) AS Week_Number,
    COUNT(*) AS Promo_Transactions
FROM Transactions AS t
INNER JOIN Product AS p
    ON t.Product_id = p.Product_Id
   AND t.Merchant_id = p.Merchant_id
INNER JOIN top_5_locations AS top5
    ON p.Merchant_Location = top5.Merchant_Location
WHERE t.Order_Date IS NOT NULL
  AND t.Promotion_ID IS NOT NULL
  AND t.Promotion_ID NOT IN (99999, 999999999)
GROUP BY
    p.Merchant_Location,
    YEARWEEK(t.Order_Date, 3) DIV 100,
    MOD(YEARWEEK(t.Order_Date, 3), 100)
ORDER BY ISO_Week_Year, Week_Number, p.Merchant_Location;


/* ================================================================
   BUSINESS TASK 10
   Average profit margin % for promoted vs. non-promoted transaction rows.
   Profit = Sale_amount - (Cost_price * Quantity)
   Profit Margin % = Profit / Sale_amount * 100
   Zero Sale_amount rows return NULL margin and are ignored by AVG().
   ================================================================ */
SELECT
    CASE
        WHEN t.Promotion_ID IS NOT NULL
         AND t.Promotion_ID NOT IN (99999, 999999999)
        THEN 'Promotion Applied'
        ELSE 'No Promotion'
    END AS Promotion_Flag,
    ROUND(
        AVG(
            100.0 * (t.Sale_amount - (p.Cost_price * t.Quantity))
            / NULLIF(t.Sale_amount, 0)
        ),
        2
    ) AS Avg_Profit_Margin_Pct
FROM Transactions AS t
INNER JOIN Product AS p
    ON t.Product_id = p.Product_Id
   AND t.Merchant_id = p.Merchant_id
GROUP BY Promotion_Flag
ORDER BY Promotion_Flag;
