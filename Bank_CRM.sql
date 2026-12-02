CREATE DATABASE bank_crm;
USE bank_crm;
SET SQL_SAFE_UPDATES = 0;

-- Step 1: check the tables imported properly (row counts)

SELECT 'customerinfo'   AS tbl, COUNT(*) AS row_count FROM customerinfo   UNION ALL
SELECT 'bank_churn',            COUNT(*) FROM bank_churn                  UNION ALL
SELECT 'geography',             COUNT(*) FROM geography                   UNION ALL
SELECT 'gender',                COUNT(*) FROM gender                      UNION ALL
SELECT 'exitcustomer',          COUNT(*) FROM exitcustomer                UNION ALL
SELECT 'creditcard',            COUNT(*) FROM creditcard                  UNION ALL
SELECT 'activecustomer',        COUNT(*) FROM activecustomer;

-- Step 2: fix datatypes and add primary keys on the lookup tables

ALTER TABLE geography
    MODIFY GeographyID       INT         NOT NULL,
    MODIFY GeographyLocation VARCHAR(30) NOT NULL,
    ADD PRIMARY KEY (GeographyID);
 
ALTER TABLE gender
    MODIFY GenderID       INT         NOT NULL,
    MODIFY GenderCategory VARCHAR(20) NOT NULL,
    ADD PRIMARY KEY (GenderID);
 
ALTER TABLE exitcustomer
    MODIFY ExitID       INT         NOT NULL,
    MODIFY ExitCategory VARCHAR(20) NOT NULL,
    ADD PRIMARY KEY (ExitID);
 
ALTER TABLE creditcard
    MODIFY CreditID INT         NOT NULL,
    MODIFY Category VARCHAR(30) NOT NULL,
    ADD PRIMARY KEY (CreditID);
 
ALTER TABLE activecustomer
    MODIFY ActiveID       INT         NOT NULL,
    MODIFY ActiveCategory VARCHAR(20) NOT NULL,
    ADD PRIMARY KEY (ActiveID);

-- Step 3: customerinfo - Bank_DOJ was imported as text (dd/mm/yyyy), convert to DATE
ALTER TABLE customerinfo ADD COLUMN Bank_DOJ_new DATE;
 
UPDATE customerinfo
SET Bank_DOJ_new = STR_TO_DATE(TRIM(Bank_DOJ), '%d/%m/%Y');
 
-- should be 0, otherwise stop here and check the date format
SELECT COUNT(*) AS failed_date_conversions
FROM customerinfo WHERE Bank_DOJ_new IS NULL;
 
ALTER TABLE customerinfo DROP COLUMN Bank_DOJ;
ALTER TABLE customerinfo CHANGE Bank_DOJ_new Bank_DOJ DATE NOT NULL;
 
-- datatypes + primary key
ALTER TABLE customerinfo
    MODIFY CustomerId      INT           NOT NULL,
    MODIFY Surname         VARCHAR(50)   NOT NULL,
    MODIFY Age             TINYINT UNSIGNED NOT NULL,
    MODIFY GenderID        INT           NOT NULL,
    MODIFY EstimatedSalary DECIMAL(12,2) NOT NULL,
    MODIFY GeographyID     INT           NOT NULL,
    ADD PRIMARY KEY (CustomerId);

-- Step 4: bank_churn - datatypes + primary key
ALTER TABLE bank_churn
    MODIFY CustomerId     INT           NOT NULL,
    MODIFY CreditScore    SMALLINT      NOT NULL,
    MODIFY Tenure         TINYINT       NOT NULL,
    MODIFY Balance        DECIMAL(12,2) NOT NULL,
    MODIFY NumOfProducts  TINYINT       NOT NULL,
    MODIFY HasCrCard      INT           NOT NULL,
    MODIFY IsActiveMember INT           NOT NULL,
    MODIFY Exited         INT           NOT NULL,
    ADD PRIMARY KEY (CustomerId);

-- Step 5: data discrepancy (Q26)
-- Exited is taken as correct, so someone with Exited = 1 can't still be an
-- active member. 735 rows break this.

-- 5a. evidence 
SELECT Exited, IsActiveMember, COUNT(*) AS customers
FROM bank_churn
GROUP BY Exited, IsActiveMember
ORDER BY Exited, IsActiveMember;
-- Exited=1 & IsActiveMember=1 -> 735 rows

-- 5b. fix
UPDATE bank_churn
SET IsActiveMember = 0
WHERE Exited = 1 AND IsActiveMember = 1;
 
-- 5c. check, should be 0
SELECT COUNT(*) AS remaining_discrepancies
FROM bank_churn WHERE Exited = 1 AND IsActiveMember = 1;

-- Step 6: foreign keys
ALTER TABLE customerinfo
    ADD CONSTRAINT fk_cust_gender FOREIGN KEY (GenderID)    REFERENCES gender(GenderID),
    ADD CONSTRAINT fk_cust_geo    FOREIGN KEY (GeographyID) REFERENCES geography(GeographyID);
 
ALTER TABLE bank_churn
    ADD CONSTRAINT fk_churn_cust   FOREIGN KEY (CustomerId)     REFERENCES customerinfo(CustomerId),
    ADD CONSTRAINT fk_churn_credit FOREIGN KEY (HasCrCard)      REFERENCES creditcard(CreditID),
    ADD CONSTRAINT fk_churn_active FOREIGN KEY (IsActiveMember) REFERENCES activecustomer(ActiveID),
    ADD CONSTRAINT fk_churn_exit   FOREIGN KEY (Exited)         REFERENCES exitcustomer(ExitID);

-- Step 7: final checks
DESCRIBE customerinfo;
DESCRIBE bank_churn;
 
-- missing values (all should be 0)
SELECT
  SUM(Surname IS NULL OR TRIM(Surname) = '') AS blank_surname,
  SUM(Bank_DOJ IS NULL)                      AS null_doj,
  SUM(EstimatedSalary IS NULL)               AS null_salary
FROM customerinfo;
 
-- customers with no churn row (should be 0)
SELECT COUNT(*) AS customers_without_churn_row
FROM customerinfo c LEFT JOIN bank_churn b ON b.CustomerId = c.CustomerId
WHERE b.CustomerId IS NULL;
 
SET SQL_SAFE_UPDATES = 1;

DESCRIBE bank_churn;


-- OBJECTIVE QUESTIONS
-- =====================================================================
USE bank_crm;
 
-- Q1. Balance distribution across regions 
SELECT ge.GeographyLocation,
       COUNT(*)                                   AS customers,
       ROUND(SUM(b.Balance), 2)                   AS total_balance,
       ROUND(AVG(b.Balance), 2)                   AS avg_balance,
       ROUND(MIN(b.Balance), 2)                   AS min_balance,
       ROUND(MAX(b.Balance), 2)                   AS max_balance,
       SUM(b.Balance = 0)                         AS zero_balance_customers,
       ROUND(AVG(NULLIF(b.Balance, 0)), 2)        AS avg_balance_excl_zero,
       ROUND(100 * SUM(b.Balance) / SUM(SUM(b.Balance)) OVER (), 2) AS pct_of_total_balance
FROM customerinfo c
JOIN bank_churn  b  ON b.CustomerId   = c.CustomerId
JOIN geography   ge ON ge.GeographyID = c.GeographyID
GROUP BY ge.GeographyLocation
ORDER BY total_balance DESC;
 
-- Q2. Top 5 salaries in the last quarter of the year
-- Only date column is Bank_DOJ, so last quarter = joined in Oct-Dec.
-- 2A. Q4 of the latest year in the data (2019)
SELECT c.CustomerId, c.Surname, c.EstimatedSalary, c.Bank_DOJ
FROM customerinfo c
WHERE QUARTER(c.Bank_DOJ) = 4
  AND YEAR(c.Bank_DOJ) = (SELECT MAX(YEAR(Bank_DOJ)) FROM customerinfo)
ORDER BY c.EstimatedSalary DESC
LIMIT 5;
 
-- 2B. Q4 across all years (other way to read the question)
SELECT c.CustomerId, c.Surname, c.EstimatedSalary, c.Bank_DOJ
FROM customerinfo c
WHERE QUARTER(c.Bank_DOJ) = 4
ORDER BY c.EstimatedSalary DESC
LIMIT 5;
 
-- Q3. Avg number of products for credit card holders
SELECT ROUND(AVG(NumOfProducts), 4) AS avg_products_credit_card_holders,
       COUNT(*)                     AS credit_card_holders
FROM bank_churn
WHERE HasCrCard = 1;
 
-- Q4. Churn rate by gender for the latest year (year from Bank_DOJ)
SELECT YEAR(c.Bank_DOJ)                          AS join_year,
       g.GenderCategory,
       COUNT(*)                                  AS customers,
       SUM(b.Exited)                             AS exited_customers,
       ROUND(100 * SUM(b.Exited) / COUNT(*), 2)  AS churn_rate_pct
FROM customerinfo c
JOIN bank_churn b ON b.CustomerId = c.CustomerId
JOIN gender     g ON g.GenderID   = c.GenderID
WHERE YEAR(c.Bank_DOJ) = (SELECT MAX(YEAR(Bank_DOJ)) FROM customerinfo)
GROUP BY YEAR(c.Bank_DOJ), g.GenderCategory;
 
-- Q5. Avg credit score, exited vs retained
SELECT e.ExitCategory,
       COUNT(*)                     AS customers,
       ROUND(AVG(b.CreditScore), 2) AS avg_credit_score
FROM bank_churn b
JOIN exitcustomer e ON e.ExitID = b.Exited
GROUP BY e.ExitCategory;
 
-- Q6. Which gender earns more on average, and how does that compare to active accounts
SELECT g.GenderCategory,
       ROUND(AVG(c.EstimatedSalary), 2)             AS avg_estimated_salary,
       COUNT(*)                                     AS total_customers,
       SUM(b.IsActiveMember)                        AS active_accounts,
       ROUND(100 * SUM(b.IsActiveMember) / COUNT(*), 2) AS active_pct
FROM customerinfo c
JOIN bank_churn b ON b.CustomerId = c.CustomerId
JOIN gender     g ON g.GenderID   = c.GenderID
GROUP BY g.GenderCategory
ORDER BY avg_estimated_salary DESC;
 
-- Q7. Credit score segments, which one has the highest exit rate
WITH seg AS (
    SELECT CASE WHEN CreditScore >= 800 THEN 'Excellent (800-850)'
                WHEN CreditScore >= 740 THEN 'Very Good (740-799)'
                WHEN CreditScore >= 670 THEN 'Good (670-739)'
                WHEN CreditScore >= 580 THEN 'Fair (580-669)'
                ELSE 'Poor (300-579)' END AS credit_segment,
           Exited
    FROM bank_churn
)
SELECT credit_segment,
       COUNT(*)                         AS customers,
       SUM(Exited)                      AS exited_customers,
       ROUND(100 * AVG(Exited), 2)      AS exit_rate_pct
FROM seg
GROUP BY credit_segment
ORDER BY exit_rate_pct DESC;
 
-- Q8. Region with the most active customers with tenure > 5 years
SELECT ge.GeographyLocation,
       COUNT(*) AS active_customers_tenure_gt_5
FROM customerinfo c
JOIN bank_churn b  ON b.CustomerId   = c.CustomerId
JOIN geography  ge ON ge.GeographyID = c.GeographyID
WHERE b.IsActiveMember = 1
  AND b.Tenure > 5
GROUP BY ge.GeographyLocation
ORDER BY active_customers_tenure_gt_5 DESC;
 
-- Q9. Effect of having a credit card on churn
SELECT cc.Category                              AS credit_card_status,
       COUNT(*)                                 AS customers,
       SUM(b.Exited)                            AS exited_customers,
       ROUND(100 * SUM(b.Exited) / COUNT(*), 2) AS churn_rate_pct
FROM bank_churn b
JOIN creditcard cc ON cc.CreditID = b.HasCrCard
GROUP BY cc.Category
ORDER BY churn_rate_pct DESC;
 
-- Q10. Most common number of products among exited customers
SELECT NumOfProducts,
       COUNT(*) AS exited_customers,
       ROUND(100 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS pct_of_exited
FROM bank_churn
WHERE Exited = 1
GROUP BY NumOfProducts
ORDER BY exited_customers DESC;
 
-- Q11. Joining trend over time and seasonality
-- 11A. by year
SELECT YEAR(Bank_DOJ) AS join_year, COUNT(*) AS customers_joined
FROM customerinfo
GROUP BY YEAR(Bank_DOJ)
ORDER BY join_year;
 
-- 11B. by year-month (for the line chart)
SELECT YEAR(Bank_DOJ)  AS join_year,
       MONTH(Bank_DOJ) AS join_month,
       DATE_FORMAT(Bank_DOJ, '%Y-%m') AS year_month_label,
       COUNT(*) AS customers_joined
FROM customerinfo
GROUP BY YEAR(Bank_DOJ), MONTH(Bank_DOJ), DATE_FORMAT(Bank_DOJ, '%Y-%m')
ORDER BY join_year, join_month;
 
-- 11C. seasonality by month, all years together
SELECT MONTH(Bank_DOJ)     AS month_no,
       MONTHNAME(Bank_DOJ) AS month_name,
       COUNT(*)            AS customers_joined,
       ROUND(100 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS pct_of_all_joiners
FROM customerinfo
GROUP BY MONTH(Bank_DOJ), MONTHNAME(Bank_DOJ)
ORDER BY month_no;
 
-- 11D. seasonality by quarter and year
SELECT YEAR(Bank_DOJ)    AS join_year,
       QUARTER(Bank_DOJ) AS join_quarter,
       COUNT(*)          AS customers_joined
FROM customerinfo
GROUP BY YEAR(Bank_DOJ),QUARTER(Bank_DOJ)
ORDER BY join_year, join_quarter;
 
-- Q12. Number of products vs balance for exited customers
-- 12A. avg balance by product count
SELECT NumOfProducts,
       COUNT(*)                   AS exited_customers,
       ROUND(AVG(Balance), 2)     AS avg_balance,
       ROUND(MIN(Balance), 2)     AS min_balance,
       ROUND(MAX(Balance), 2)     AS max_balance,
       SUM(Balance = 0)           AS zero_balance_customers
FROM bank_churn
WHERE Exited = 1
GROUP BY NumOfProducts
ORDER BY NumOfProducts;
 
-- 12B. correlation (Pearson) between NumOfProducts and Balance, exited only
WITH d AS (
    SELECT NumOfProducts - AVG(NumOfProducts) OVER () AS dx,
           Balance       - AVG(Balance)       OVER () AS dy
    FROM bank_churn
    WHERE Exited = 1
)
SELECT ROUND(SUM(dx * dy) / SQRT(SUM(dx * dx) * SUM(dy * dy)), 4) AS correlation_products_balance_exited
FROM d;
 
-- Q13. Balance outliers among retained customers (IQR method)
-- outlier = below Q1 - 1.5*IQR or above Q3 + 1.5*IQR
-- 13A. all retained customers, zeros included
WITH ranked AS (
    SELECT Balance,
           ROW_NUMBER() OVER (ORDER BY Balance) AS rn,
           COUNT(*)     OVER ()                 AS n
    FROM bank_churn
    WHERE Exited = 0
),
bounds AS (
    SELECT MIN(CASE WHEN rn >= 0.25 * n THEN Balance END) AS q1,
           MIN(CASE WHEN rn >= 0.75 * n THEN Balance END) AS q3
    FROM ranked
)
SELECT bd.q1, bd.q3,
       bd.q3 - bd.q1                              AS iqr,
       bd.q1 - 1.5 * (bd.q3 - bd.q1)              AS lower_fence,
       bd.q3 + 1.5 * (bd.q3 - bd.q1)              AS upper_fence,
       SUM(b.Balance < bd.q1 - 1.5 * (bd.q3 - bd.q1)) AS low_outliers,
       SUM(b.Balance > bd.q3 + 1.5 * (bd.q3 - bd.q1)) AS high_outliers,
       COUNT(*)                                   AS retained_customers
FROM bank_churn b
CROSS JOIN bounds bd
WHERE b.Exited = 0
GROUP BY bd.q1, bd.q3;
 
-- 13B. same thing without the zero balances (they pull Q1 down)
WITH ranked AS (
    SELECT Balance,
           ROW_NUMBER() OVER (ORDER BY Balance) AS rn,
           COUNT(*)     OVER ()                 AS n
    FROM bank_churn
    WHERE Exited = 0 AND Balance > 0
),
bounds AS (
    SELECT MIN(CASE WHEN rn >= 0.25 * n THEN Balance END) AS q1,
           MIN(CASE WHEN rn >= 0.75 * n THEN Balance END) AS q3
    FROM ranked
)
SELECT bd.q1, bd.q3,
       bd.q3 - bd.q1                              AS iqr,
       bd.q1 - 1.5 * (bd.q3 - bd.q1)              AS lower_fence,
       bd.q3 + 1.5 * (bd.q3 - bd.q1)              AS upper_fence,
       SUM(b.Balance < bd.q1 - 1.5 * (bd.q3 - bd.q1)) AS low_outliers,
       SUM(b.Balance > bd.q3 + 1.5 * (bd.q3 - bd.q1)) AS high_outliers,
       COUNT(*)                                   AS retained_nonzero_customers
FROM bank_churn b
CROSS JOIN bounds bd
WHERE b.Exited = 0 AND b.Balance > 0
GROUP BY bd.q1, bd.q3;
 
-- Q14. Number of tables, and which ones only have categorical columns
SELECT COUNT(*) AS total_tables
FROM information_schema.tables
WHERE table_schema = 'bank_crm' AND table_type = 'BASE TABLE';
 
SELECT table_name, column_name, data_type
FROM information_schema.columns
WHERE table_schema = 'bank_crm'
ORDER BY table_name, ordinal_position;
 
-- Q15. Gender-wise avg income in each GeographyID, ranked
SELECT c.GeographyID,
       ge.GeographyLocation,
       g.GenderCategory,
       ROUND(AVG(c.EstimatedSalary), 2) AS avg_income,
       RANK() OVER (PARTITION BY c.GeographyID
                    ORDER BY AVG(c.EstimatedSalary) DESC) AS income_rank
FROM customerinfo c
JOIN gender    g  ON g.GenderID     = c.GenderID
JOIN geography ge ON ge.GeographyID = c.GeographyID
GROUP BY c.GeographyID, ge.GeographyLocation, g.GenderCategory
ORDER BY c.GeographyID, income_rank;
 
-- Q16. Avg tenure of exited customers by age bracket
-- The brackets in the question (30-50 and 50+) overlap, so I used
-- 18-30, 31-50 and 51+ instead.
SELECT CASE WHEN c.Age BETWEEN 18 AND 30 THEN '18-30'
            WHEN c.Age BETWEEN 31 AND 50 THEN '31-50'
            ELSE '51+' END               AS age_bracket,
       COUNT(*)                          AS exited_customers,
       ROUND(AVG(b.Tenure), 3)           AS avg_tenure_years
FROM customerinfo c
JOIN bank_churn b ON b.CustomerId = c.CustomerId
WHERE b.Exited = 1
GROUP BY age_bracket
ORDER BY MIN(c.Age);
 
-- Q17. Correlation between salary and balance (Pearson)
-- 17A. overall
WITH d AS (
    SELECT c.EstimatedSalary - AVG(c.EstimatedSalary) OVER () AS dx,
           b.Balance         - AVG(b.Balance)         OVER () AS dy
    FROM customerinfo c
    JOIN bank_churn b ON b.CustomerId = c.CustomerId
)
SELECT ROUND(SUM(dx * dy) / SQRT(SUM(dx * dx) * SUM(dy * dy)), 4) AS corr_salary_balance_overall
FROM d;
 
-- 17B. split by Exited (0 = retained, 1 = exited)
WITH d AS (
    SELECT b.Exited,
           c.EstimatedSalary - AVG(c.EstimatedSalary) OVER (PARTITION BY b.Exited) AS dx,
           b.Balance         - AVG(b.Balance)         OVER (PARTITION BY b.Exited) AS dy
    FROM customerinfo c
    JOIN bank_churn b ON b.CustomerId = c.CustomerId
)
SELECT Exited,
       ROUND(SUM(dx * dy) / SQRT(SUM(dx * dx) * SUM(dy * dy)), 4) AS corr_salary_balance
FROM d
GROUP BY Exited;
 
-- Q18. Correlation between salary and credit score
WITH d AS (
    SELECT c.EstimatedSalary - AVG(c.EstimatedSalary) OVER () AS dx,
           b.CreditScore     - AVG(b.CreditScore)     OVER () AS dy
    FROM customerinfo c
    JOIN bank_churn b ON b.CustomerId = c.CustomerId
)
SELECT ROUND(SUM(dx * dy) / SQRT(SUM(dx * dx) * SUM(dy * dy)), 4) AS corr_salary_creditscore
FROM d;
 
-- Q19. Rank credit score buckets by number of churned customers
WITH seg AS (
    SELECT CASE WHEN CreditScore >= 800 THEN 'Excellent (800-850)'
                WHEN CreditScore >= 740 THEN 'Very Good (740-799)'
                WHEN CreditScore >= 670 THEN 'Good (670-739)'
                WHEN CreditScore >= 580 THEN 'Fair (580-669)'
                ELSE 'Poor (300-579)' END AS credit_segment,
           Exited
    FROM bank_churn
),
churned AS (
    SELECT credit_segment, SUM(Exited) AS churned_customers
    FROM seg
    GROUP BY credit_segment
)
SELECT credit_segment,
       churned_customers,
       RANK() OVER (ORDER BY churned_customers DESC) AS rank_by_churned
FROM churned
ORDER BY rank_by_churned;
 
-- Q20. Credit card holders per age bucket, and the buckets below the average
-- (same 3 buckets as Q16)
-- 20A. count per bucket
WITH bucket AS (
    SELECT CASE WHEN c.Age BETWEEN 18 AND 30 THEN '18-30'
                WHEN c.Age BETWEEN 31 AND 50 THEN '31-50'
                ELSE '51+' END AS age_bucket,
           COUNT(*) AS credit_card_customers
    FROM customerinfo c
    JOIN bank_churn b ON b.CustomerId = c.CustomerId
    WHERE b.HasCrCard = 1
    GROUP BY age_bucket
)
SELECT age_bucket, credit_card_customers,
       ROUND((SELECT AVG(credit_card_customers) FROM bucket), 2) AS avg_per_bucket
FROM bucket
ORDER BY age_bucket;
 
-- 20B. only buckets below the average
WITH bucket AS (
    SELECT CASE WHEN c.Age BETWEEN 18 AND 30 THEN '18-30'
                WHEN c.Age BETWEEN 31 AND 50 THEN '31-50'
                ELSE '51+' END AS age_bucket,
           COUNT(*) AS credit_card_customers
    FROM customerinfo c
    JOIN bank_churn b ON b.CustomerId = c.CustomerId
    WHERE b.HasCrCard = 1
    GROUP BY age_bucket
)
SELECT age_bucket, credit_card_customers
FROM bucket
WHERE credit_card_customers < (SELECT AVG(credit_card_customers) FROM bucket);
 
-- Q21. Rank locations by churned customers and by avg balance
SELECT ge.GeographyLocation,
       SUM(b.Exited)                                   AS churned_customers,
       ROUND(AVG(b.Balance), 2)                        AS avg_balance,
       RANK() OVER (ORDER BY SUM(b.Exited) DESC)       AS rank_by_churned,
       RANK() OVER (ORDER BY AVG(b.Balance) DESC)      AS rank_by_avg_balance
FROM customerinfo c
JOIN bank_churn b  ON b.CustomerId   = c.CustomerId
JOIN geography  ge ON ge.GeographyID = c.GeographyID
GROUP BY ge.GeographyLocation
ORDER BY rank_by_churned;
 
-- Q22. CustomerID_Surname column
-- 22A. just display it
SELECT CustomerId, Surname,
       CONCAT(CustomerId, '_', Surname) AS CustomerID_Surname
FROM customerinfo
LIMIT 20;
 
-- 22B. to store it permanently as a column ]
-- ALTER TABLE customerinfo
--   ADD COLUMN CustomerID_Surname VARCHAR(70)
--   GENERATED ALWAYS AS (CONCAT(CustomerId, '_', Surname)) STORED;
 
-- Q23. ExitCategory in bank_churn without a JOIN (correlated subquery)
SELECT b.CustomerId, b.Exited,
       (SELECT e.ExitCategory
        FROM exitcustomer e
        WHERE e.ExitID = b.Exited) AS ExitCategory
FROM bank_churn b
LIMIT 20;
 
-- Q24. Missing values - explained in the report. This just confirms there
-- are no NULLs left in the main tables.
SELECT
  (SELECT COUNT(*) FROM activecustomer WHERE ActiveID IS NULL OR ActiveCategory IS NULL) AS null_rows_activecustomer,
  (SELECT COUNT(*) FROM bank_churn WHERE CreditScore IS NULL OR Balance IS NULL OR Tenure IS NULL) AS null_rows_bank_churn,
  (SELECT COUNT(*) FROM customerinfo WHERE Surname IS NULL OR EstimatedSalary IS NULL OR Bank_DOJ IS NULL) AS null_rows_customerinfo;
 
-- Q25. Customer id, surname and active status for surnames ending in "on"
SELECT c.CustomerId,
       c.Surname,
       a.ActiveCategory AS active_status
FROM customerinfo c
JOIN bank_churn     b ON b.CustomerId     = c.CustomerId
JOIN activecustomer a ON a.ActiveID       = b.IsActiveMember
WHERE c.Surname LIKE '%on'
ORDER BY c.Surname, c.CustomerId;
 
-- Q26. Data discrepancy - already done in Step 5 above
-- (Exited=1 and IsActiveMember=1 -> 735 rows before the fix)
 
-- =====================================================================
-- Extra queries for the subjective questions
-- =====================================================================
 
-- B1. overall churn rate
SELECT COUNT(*) AS customers, SUM(Exited) AS exited,
       ROUND(100 * AVG(Exited), 2) AS overall_churn_rate_pct
FROM bank_churn;
 
-- B2. churn rate by joining year
SELECT YEAR(c.Bank_DOJ) AS join_year,
       COUNT(*)         AS customers,
       SUM(b.Exited)    AS exited,
       ROUND(100 * AVG(b.Exited), 2) AS churn_rate_pct
FROM customerinfo c
JOIN bank_churn b ON b.CustomerId = c.CustomerId
GROUP BY YEAR(c.Bank_DOJ)
ORDER BY join_year;
 
-- B3. churn by geography
SELECT ge.GeographyLocation, COUNT(*) AS customers, SUM(b.Exited) AS exited,
       ROUND(100 * AVG(b.Exited), 2) AS churn_rate_pct,
       ROUND(100 * AVG(b.IsActiveMember), 2) AS active_pct,
       ROUND(AVG(b.Balance), 2) AS avg_balance,
       ROUND(AVG(c.EstimatedSalary), 2) AS avg_salary
FROM customerinfo c
JOIN bank_churn b  ON b.CustomerId   = c.CustomerId
JOIN geography  ge ON ge.GeographyID = c.GeographyID
GROUP BY ge.GeographyLocation
ORDER BY churn_rate_pct DESC;
 
-- B4. churn by gender
SELECT g.GenderCategory, COUNT(*) AS customers, SUM(b.Exited) AS exited,
       ROUND(100 * AVG(b.Exited), 2) AS churn_rate_pct
FROM customerinfo c
JOIN bank_churn b ON b.CustomerId = c.CustomerId
JOIN gender     g ON g.GenderID   = c.GenderID
GROUP BY g.GenderCategory;
 
-- B5. churn by age bracket
SELECT CASE WHEN c.Age BETWEEN 18 AND 30 THEN '18-30'
            WHEN c.Age BETWEEN 31 AND 40 THEN '31-40'
            WHEN c.Age BETWEEN 41 AND 50 THEN '41-50'
            WHEN c.Age BETWEEN 51 AND 60 THEN '51-60'
            ELSE '60+' END AS age_bracket,
       COUNT(*) AS customers, SUM(b.Exited) AS exited,
       ROUND(100 * AVG(b.Exited), 2) AS churn_rate_pct
FROM customerinfo c
JOIN bank_churn b ON b.CustomerId = c.CustomerId
GROUP BY age_bracket
ORDER BY MIN(c.Age);
 
-- B6. churn by number of products
SELECT NumOfProducts, COUNT(*) AS customers, SUM(Exited) AS exited,
       ROUND(100 * AVG(Exited), 2) AS churn_rate_pct
FROM bank_churn
GROUP BY NumOfProducts
ORDER BY NumOfProducts;
 
-- B7. churn by activity status (after the 735-row fix)
SELECT IsActiveMember, COUNT(*) AS customers, SUM(Exited) AS exited,
       ROUND(100 * AVG(Exited), 2) AS churn_rate_pct
FROM bank_churn
GROUP BY IsActiveMember;
 
-- B8. churn by tenure
SELECT Tenure, COUNT(*) AS customers, SUM(Exited) AS exited,
       ROUND(100 * AVG(Exited), 2) AS churn_rate_pct,
       ROUND(AVG(Balance), 2)        AS avg_balance,
       ROUND(AVG(NumOfProducts), 2)  AS avg_products,
       ROUND(100 * AVG(IsActiveMember), 2) AS active_pct
FROM bank_churn
GROUP BY Tenure
ORDER BY Tenure;
 
-- B9. products vs credit card vs activity
SELECT NumOfProducts, HasCrCard, IsActiveMember,
       COUNT(*) AS customers,
       ROUND(100 * AVG(Exited), 2) AS churn_rate_pct
FROM bank_churn
GROUP BY NumOfProducts, HasCrCard, IsActiveMember
ORDER BY NumOfProducts, HasCrCard, IsActiveMember;
 
-- B10. churn by balance band
SELECT CASE WHEN Balance = 0 THEN '1. Zero balance'
            WHEN Balance < 100000 THEN '2. Under 100k'
            WHEN Balance < 150000 THEN '3. 100k-150k'
            ELSE '4. 150k+' END AS balance_band,
       COUNT(*) AS customers,
       SUM(Exited) AS exited,
       ROUND(100 * AVG(Exited), 2) AS churn_rate_pct
FROM bank_churn
GROUP BY balance_band
ORDER BY balance_band;

-- =====================================================================
USE bank_crm;
 
-- X1. Does salary have any link to churn?
-- X1A. avg salary and age, exited vs retained
SELECT e.ExitCategory,
       COUNT(*)                         AS customers,
       ROUND(AVG(c.EstimatedSalary), 2) AS avg_salary,
       ROUND(AVG(c.Age), 2)             AS avg_age
FROM customerinfo c
JOIN bank_churn b   ON b.CustomerId = c.CustomerId
JOIN exitcustomer e ON e.ExitID     = b.Exited
GROUP BY e.ExitCategory;
 
-- X1B. churn rate by salary band
SELECT CASE WHEN c.EstimatedSalary < 50000  THEN '1. Under 50k'
            WHEN c.EstimatedSalary < 100000 THEN '2. 50k-100k'
            WHEN c.EstimatedSalary < 150000 THEN '3. 100k-150k'
            ELSE '4. 150k+' END          AS salary_band,
       COUNT(*)                          AS customers,
       SUM(b.Exited)                     AS exited,
       ROUND(100 * AVG(b.Exited), 2)     AS churn_rate_pct
FROM customerinfo c
JOIN bank_churn b ON b.CustomerId = c.CustomerId
GROUP BY salary_band
ORDER BY salary_band;
 
-- X2. Churn by geography and gender
SELECT ge.GeographyLocation, g.GenderCategory,
       COUNT(*)                      AS customers,
       SUM(b.Exited)                 AS exited,
       ROUND(100 * AVG(b.Exited), 2) AS churn_rate_pct
FROM customerinfo c
JOIN bank_churn b  ON b.CustomerId   = c.CustomerId
JOIN gender     g  ON g.GenderID     = c.GenderID
JOIN geography  ge ON ge.GeographyID = c.GeographyID
GROUP BY ge.GeographyLocation, g.GenderCategory
ORDER BY churn_rate_pct DESC;
 
-- X3. Customer segments using demographics + account details
SELECT ge.GeographyLocation,
       g.GenderCategory,
       CASE WHEN c.Age < 31 THEN '18-30'
            WHEN c.Age < 41 THEN '31-40'
            WHEN c.Age < 51 THEN '41-50'
            WHEN c.Age < 61 THEN '51-60'
            ELSE '60+' END                         AS age_group,
       CASE WHEN b.Balance = 0 THEN 'Zero balance'
            WHEN b.Balance < 100000 THEN 'Balance <100k'
            ELSE 'Balance 100k+' END               AS balance_group,
       CASE WHEN b.NumOfProducts = 1 THEN '1 product'
            WHEN b.NumOfProducts = 2 THEN '2 products'
            ELSE '3-4 products' END                AS product_group,
       COUNT(*)                                    AS customers,
       SUM(b.Exited)                               AS exited,
       ROUND(100 * AVG(b.Exited), 2)               AS churn_rate_pct,
       ROUND(AVG(b.Balance), 2)                    AS avg_balance,
       ROUND(SUM(CASE WHEN b.Exited = 1 THEN b.Balance ELSE 0 END), 2) AS balance_lost
FROM customerinfo c
JOIN bank_churn b  ON b.CustomerId   = c.CustomerId
JOIN gender     g  ON g.GenderID     = c.GenderID
JOIN geography  ge ON ge.GeographyID = c.GeographyID
GROUP BY ge.GeographyLocation, g.GenderCategory, age_group, balance_group, product_group
HAVING COUNT(*) >= 30
ORDER BY churn_rate_pct DESC;
 
-- X4. Balance lost to churn by region
SELECT ge.GeographyLocation,
       ROUND(SUM(b.Balance), 2)                                         AS total_balance,
       ROUND(SUM(CASE WHEN b.Exited = 1 THEN b.Balance ELSE 0 END), 2)  AS balance_of_exited,
       ROUND(100 * SUM(CASE WHEN b.Exited = 1 THEN b.Balance ELSE 0 END)
                 / SUM(b.Balance), 2)                                   AS pct_balance_lost
FROM customerinfo c
JOIN bank_churn b  ON b.CustomerId   = c.CustomerId
JOIN geography  ge ON ge.GeographyID = c.GeographyID
GROUP BY ge.GeographyLocation
ORDER BY balance_of_exited DESC;
 
-- X5. Simple rule-based churn risk score (for the dashboard)
-- Points: age 41-60 (+2), Germany (+2), female (+1),
--         3-4 products (+3), 1 product (+1), balance >= 100k (+1)
-- I left IsActiveMember out on purpose: after the Q26 fix it comes straight
-- from Exited, so using it would give away the answer.
-- Tiers: 0-2 Low, 3-4 Medium, 5+ High
-- X5A. preview first 20 rows
SELECT c.CustomerId, c.Surname, c.Age, b.NumOfProducts, b.Balance,
       (CASE WHEN c.Age BETWEEN 41 AND 60 THEN 2 ELSE 0 END
      + CASE WHEN c.GeographyID = 3 THEN 2 ELSE 0 END
      + CASE WHEN c.GenderID = 2 THEN 1 ELSE 0 END
      + CASE WHEN b.NumOfProducts >= 3 THEN 3
             WHEN b.NumOfProducts = 1 THEN 1 ELSE 0 END
      + CASE WHEN b.Balance >= 100000 THEN 1 ELSE 0 END) AS risk_score
FROM customerinfo c
JOIN bank_churn b ON b.CustomerId = c.CustomerId
LIMIT 20;
 
-- X5B. check if churn actually goes up with the risk tier
WITH scored AS (
    SELECT b.Exited,
           (CASE WHEN c.Age BETWEEN 41 AND 60 THEN 2 ELSE 0 END
          + CASE WHEN c.GeographyID = 3 THEN 2 ELSE 0 END
          + CASE WHEN c.GenderID = 2 THEN 1 ELSE 0 END
          + CASE WHEN b.NumOfProducts >= 3 THEN 3
                 WHEN b.NumOfProducts = 1 THEN 1 ELSE 0 END
          + CASE WHEN b.Balance >= 100000 THEN 1 ELSE 0 END) AS risk_score
    FROM customerinfo c
    JOIN bank_churn b ON b.CustomerId = c.CustomerId
)
SELECT CASE WHEN risk_score <= 2 THEN '1. Low'
            WHEN risk_score <= 4 THEN '2. Medium'
            ELSE '3. High' END                AS risk_tier,
       COUNT(*)                               AS customers,
       SUM(Exited)                            AS exited,
       ROUND(100 * AVG(Exited), 2)            AS churn_rate_pct
FROM scored
GROUP BY risk_tier
ORDER BY risk_tier;
 
-- Last task: rename HasCrCard to Has_creditcard
ALTER TABLE bank_churn RENAME COLUMN HasCrCard TO Has_creditcard;
-- ALTER TABLE bank_churn RENAME COLUMN Has_creditcard  TO HasCrCard;

-- ALTER TABLE bank_churn CHANGE HasCrCard Has_creditcard INT NOT NULL;
 
DESCRIBE bank_churn;