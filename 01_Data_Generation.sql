-- =========================================================================================
-- PROJECT: Enterprise SaaS Revenue Intelligence System
-- SCRIPT: 01_Data_Generation.sql (MySQL Version)
-- DESCRIPTION: Creates the database, raw tables, and populates 24 months of synthetic data.
-- =========================================================================================

-- 1. INITIALIZE DATABASE
CREATE DATABASE IF NOT EXISTS SaaS_Revenue_Intelligence;
USE SaaS_Revenue_Intelligence;

-- 2. CLEAN UP EXISTING TABLES
DROP TABLE IF EXISTS raw_fact_transactions;
DROP TABLE IF EXISTS raw_fact_marketing_spend;
DROP TABLE IF EXISTS raw_dim_customers;
DROP TABLE IF EXISTS raw_dim_regions;
DROP TABLE IF EXISTS raw_dim_date;

-- 3. CREATE RAW TABLES
CREATE TABLE raw_dim_regions (
    region_id INT AUTO_INCREMENT PRIMARY KEY, 
    region VARCHAR(50), 
    country VARCHAR(50), 
    sales_rep VARCHAR(50), 
    market_maturity VARCHAR(20), 
    monthly_revenue_target DECIMAL(18,2)
);

CREATE TABLE raw_dim_customers (
    customer_id INT AUTO_INCREMENT PRIMARY KEY, 
    region_id INT, 
    industry VARCHAR(50), 
    acquisition_date DATE, 
    churn_date DATE, 
    churn_flag INT, 
    tier VARCHAR(20)
) AUTO_INCREMENT=1000;

CREATE TABLE raw_fact_transactions (
    transaction_id INT AUTO_INCREMENT PRIMARY KEY, 
    customer_id INT, 
    region_id INT, 
    transaction_date DATE, 
    mrr_amount DECIMAL(18,2), 
    product_tier VARCHAR(20)
);

CREATE TABLE raw_fact_marketing_spend (
    spend_id INT AUTO_INCREMENT PRIMARY KEY, 
    region_id INT, 
    spend_date DATE, 
    channel VARCHAR(50), 
    campaign_cost DECIMAL(18,2), 
    leads_generated INT
);

-- 4. POPULATE REGIONS (Injecting the static "Plan" targets)
INSERT INTO raw_dim_regions (region, country, sales_rep, market_maturity, monthly_revenue_target) 
VALUES
('North America', 'USA', 'Sarah Jenkins', 'Mature', 500000),
('North America', 'Canada', 'Mike Ross', 'Mature', 150000),
('EMEA', 'UK', 'Liam Smith', 'Mature', 300000),
('APAC', 'Singapore', 'Chen Wei', 'Emerging', 250000), 
('LATAM', 'Brazil', 'Ana Silva', 'Emerging', 200000);  

-- 5. GENERATE 24 MONTHS OF DATE DIMENSION
SET cte_max_recursion_depth = 1000;

CREATE TABLE raw_dim_date AS
WITH RECURSIVE DateCTE AS (
    SELECT CAST('2022-01-01' AS DATE) AS DateValue
    UNION ALL
    SELECT DATE_ADD(DateValue, INTERVAL 1 DAY)
    FROM DateCTE 
    WHERE DateValue < '2023-12-31'
)
SELECT * FROM DateCTE;

-- 6. GENERATE CUSTOMERS (Stored Procedure needed for loop in MySQL)
DELIMITER //
CREATE PROCEDURE GenerateCustomers()
BEGIN
    DECLARE i INT DEFAULT 1;
    DECLARE v_RegId INT;
    DECLARE v_AcqDate DATE;
    DECLARE v_IsEmerging INT;
    DECLARE v_ChurnFlag INT;
    DECLARE v_ChurnDate DATE;
    DECLARE v_StartDate DATE DEFAULT '2022-01-01';
    
    WHILE i <= 800 DO
        SET v_RegId = FLOOR(1 + (RAND() * 5));
        SET v_AcqDate = DATE_ADD(v_StartDate, INTERVAL FLOOR(RAND() * 600) DAY);
        SET v_IsEmerging = IF(v_RegId IN (4,5), 1, 0);
        
        SET v_ChurnFlag = IF((RAND() * 100) < IF(v_IsEmerging=1, 38, 15), 1, 0);
        SET v_ChurnDate = IF(v_ChurnFlag = 1, DATE_ADD(v_AcqDate, INTERVAL FLOOR(30 + (RAND() * 200)) DAY), NULL);
        
        INSERT INTO raw_dim_customers (region_id, industry, acquisition_date, churn_date, churn_flag, tier)
        VALUES (
            v_RegId, 
            ELT(FLOOR(1 + (RAND() * 4)), 'Tech', 'Finance', 'Healthcare', 'Retail'), 
            v_AcqDate, 
            v_ChurnDate, 
            v_ChurnFlag, 
            ELT(FLOOR(1 + (RAND() * 3)), 'Starter', 'Pro', 'Enterprise')
        );
        SET i = i + 1;
    END WHILE;
END //
DELIMITER ;

CALL GenerateCustomers();
DROP PROCEDURE GenerateCustomers();

-- 7. GENERATE TRANSACTIONS
INSERT INTO raw_fact_transactions (customer_id, region_id, transaction_date, mrr_amount, product_tier)
SELECT 
    c.customer_id, 
    c.region_id, 
    d.DateValue,
    (CASE c.tier WHEN 'Starter' THEN 500 WHEN 'Pro' THEN 1500 ELSE 5000 END) * 
    (CASE WHEN c.region_id IN (4,5) THEN 0.82 ELSE 1.0 END) AS mrr_amount, 
    c.tier
FROM raw_dim_customers c
JOIN raw_dim_date d ON d.DateValue >= c.acquisition_date 
WHERE d.DateValue = LAST_DAY(d.DateValue) 
AND (c.churn_date IS NULL OR d.DateValue <= c.churn_date);

-- 8. GENERATE MARKETING SPEND
INSERT INTO raw_fact_marketing_spend (region_id, spend_date, channel, campaign_cost, leads_generated)
SELECT 
    r.region_id, 
    d.DateValue, 
    ELT(FLOOR(1 + (RAND() * 3)), 'Google Ads', 'LinkedIn', 'Events'),
    (10000 + FLOOR(RAND() * 5000)) * 
    (CASE WHEN r.region_id IN (4,5) THEN 1.25 ELSE 1.0 END) AS campaign_cost,
    (100 + FLOOR(RAND() * 50))
FROM raw_dim_regions r
CROSS JOIN raw_dim_date d
WHERE d.DateValue = LAST_DAY(d.DateValue);

-- 9. DATA VALIDATION (Check the output)
SELECT 'raw_dim_regions' AS TableName, COUNT(*) AS Row_Count FROM raw_dim_regions UNION ALL
SELECT 'raw_dim_customers', COUNT(*) FROM raw_dim_customers UNION ALL
SELECT 'raw_fact_transactions', COUNT(*) FROM raw_fact_transactions UNION ALL
SELECT 'raw_fact_marketing_spend', COUNT(*) FROM raw_fact_marketing_spend UNION ALL
SELECT 'raw_dim_date', COUNT(*) FROM raw_dim_date;
