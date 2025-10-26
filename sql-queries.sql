CREATE DATABASE Customers_transactions;
USE Customers_transactions;
SET SQL_SAFE_UPDATES = 0;
UPDATE customers SET Gender = NULL WHERE Gender ='';
UPDATE customers SET Age = NULL WHERE Age ='';
ALTER TABLE customers
MODIFY AGE INT NULL;

SELECT * FROM Customers;

CREATE TABLE Transactions
(date_new DATE,
Id_chek INT,
ID_client INT,
Count_products DECIMAL(10,3),
Sum_payment DECIMAL(10,2));

LOAD DATA INFILE "C:\\ProgramData\\MySQL\\MySQL Server 8.0\\Uploads\\TRANSACTIONS_final.csv"
INTO TABLE Transactions
FIELDS TERMINATED BY ','
LINES TERMINATED BY '\n'
IGNORE 1 ROWS;

SHOW VARIABLES LIKE 'secure_file_priv';

SELECT * FROM Transactions;

# 1

WITH monthly_activity AS (
    SELECT 
        Id_client,
        YEAR(date_new) AS y,
        MONTH(date_new) AS m
    FROM transactions
    WHERE date_new >= '2015-06-01' AND date_new < '2016-06-01'
    GROUP BY Id_client, YEAR(date_new), MONTH(date_new)
),

clients_full_year AS (
    SELECT 
        Id_client
    FROM monthly_activity
    GROUP BY Id_client
    HAVING COUNT(DISTINCT CONCAT(y, '-', m)) = 12
)
SELECT 
    t.Id_client,
    ROUND(SUM(t.Sum_payment) / COUNT(*), 2) AS avg_check,
    ROUND(SUM(t.Sum_payment) / 12, 2) AS avg_monthly_sum,
    COUNT(*) AS total_operations 
    FROM transactions t
JOIN clients_full_year cfy ON t.Id_client = cfy.Id_client
WHERE t.date_new >= '2015-06-01' AND t.date_new < '2016-06-01'
GROUP BY t.Id_client
ORDER BY avg_monthly_sum DESC;

# 2/a

SELECT 
    YEAR(date_new) AS y,
    MONTH(date_new) AS m,
    ROUND(AVG(Sum_payment), 2) AS avg_check_month
FROM transactions
WHERE date_new >= '2015-06-01' AND date_new < '2016-06-01'
GROUP BY YEAR(date_new), MONTH(date_new)
ORDER BY avg_check_month DESC;

#2/b

SELECT 
    YEAR(date_new) AS y,
    MONTH(date_new) AS m,
    COUNT(Id_chek) AS operations_per_month
FROM transactions
WHERE date_new >= '2015-06-01' AND date_new < '2016-06-01'
GROUP BY YEAR(date_new), MONTH(date_new)
ORDER BY operations_per_month DESC;

# 2/c 

SELECT 
    YEAR(date_new) AS y,
    MONTH(date_new) AS m,
    COUNT(DISTINCT Id_client) AS clients_per_month
FROM transactions
WHERE date_new >= '2015-06-01' 
  AND date_new < '2016-06-01'
GROUP BY YEAR(date_new), MONTH(date_new)
ORDER BY clients_per_month DESC;

# 2/d

SELECT 
    YEAR(date_new) AS y,
    MONTH(date_new) AS m,
    COUNT(Id_chek) AS operations_in_month,
    ROUND(
        COUNT(Id_chek) * 100.0 / (
            SELECT COUNT(*) 
            FROM transactions 
            WHERE date_new >= '2015-06-01' AND date_new < '2016-06-01'
        ), 2
    ) AS operations_share_percent,
    SUM(Sum_payment) AS sum_in_month,
    ROUND(
        SUM(Sum_payment) * 100.0 / (
            SELECT SUM(Sum_payment) 
            FROM transactions 
            WHERE date_new >= '2015-06-01' AND date_new < '2016-06-01'
        ), 2
    ) AS sum_share_percent
FROM transactions
WHERE date_new >= '2015-06-01' AND date_new < '2016-06-01'
GROUP BY YEAR(date_new), MONTH(date_new)
ORDER BY m;

# 2/e

SELECT
  pmg.y,
  pmg.m,
  pmg.Gender,
  pmg.operations,
  ROUND(pmg.operations * 100.0 / NULLIF(pmt.total_ops,0), 2) AS operations_share_percent,
  pmg.amount,
  ROUND(pmg.amount * 100.0 / NULLIF(pmt.total_amount,0), 2) AS amount_share_percent
FROM
  (SELECT 
      YEAR(t.date_new) AS y,
      MONTH(t.date_new) AS m,
      COALESCE(NULLIF(TRIM(c.Gender), ''), 'NA') AS Gender,
      COUNT(*) AS operations,
      SUM(t.Sum_payment) AS amount
    FROM transactions t
    JOIN customers c ON t.Id_client = c.Id_client
    WHERE t.date_new >= '2015-06-01' AND t.date_new < '2016-06-01'
    GROUP BY YEAR(t.date_new), MONTH(t.date_new), COALESCE(NULLIF(TRIM(c.Gender), ''), 'NA')
  ) pmg
JOIN
  (SELECT
      YEAR(date_new) AS y,
      MONTH(date_new) AS m,
      COUNT(*) AS total_ops,
      SUM(Sum_payment) AS total_amount
    FROM transactions
    WHERE date_new >= '2015-06-01' AND date_new < '2016-06-01'
    GROUP BY YEAR(date_new), MONTH(date_new)
  ) pmt
  ON pmg.y = pmt.y AND pmg.m = pmt.m
ORDER BY pmg.y DESC, pmg.m DESC, pmg.Gender;

# 3

SELECT
    age_groups.age_group,
    YEAR(t.date_new) AS y,
    QUARTER(t.date_new) AS q,
    COUNT(t.Id_chek) AS operations_count,
    SUM(t.Sum_payment) AS total_amount,
    ROUND(AVG(t.Sum_payment), 2) AS avg_payment,
    ROUND(COUNT(t.Id_chek) * 100.0 / SUM(COUNT(t.Id_chek)) OVER (PARTITION BY YEAR(t.date_new), QUARTER(t.date_new)), 2) AS operations_share_percent,
    ROUND(SUM(t.Sum_payment) * 100.0 / SUM(SUM(t.Sum_payment)) OVER (PARTITION BY YEAR(t.date_new), QUARTER(t.date_new)), 2) AS amount_share_percent
FROM transactions t
JOIN customers c ON t.Id_client = c.Id_client

JOIN (
    SELECT 
        Id_client,
        CASE 
            WHEN Age IS NULL OR Age = '' THEN 'NA'
            WHEN Age < 10 THEN '0-9'
            WHEN Age BETWEEN 10 AND 19 THEN '10-19'
            WHEN Age BETWEEN 20 AND 29 THEN '20-29'
            WHEN Age BETWEEN 30 AND 39 THEN '30-39'
            WHEN Age BETWEEN 40 AND 49 THEN '40-49'
            WHEN Age BETWEEN 50 AND 59 THEN '50-59'
            WHEN Age BETWEEN 60 AND 69 THEN '60-69'
            ELSE '70+'
        END AS age_group
    FROM customers
) age_groups ON c.Id_client = age_groups.Id_client
GROUP BY age_groups.age_group, YEAR(t.date_new), QUARTER(t.date_new)
ORDER BY y DESC, q DESC, age_groups.age_group;