-- =========================================================================================
-- PROJECT: Enterprise SaaS Revenue Intelligence System
-- SCRIPT: 02_ETL_and_Star_Schema.sql (MySQL Version)
-- DESCRIPTION: Builds the physical Star Schema layer. Includes Surrogate Keys, 
--              SCD Type 1 & 2 ETL patterns, and a pre-aggregated KPI View.
-- =========================================================================================

USE SaaS_Revenue_Intelligence;

-- 1. DROP EXISTING STAR SCHEMA TABLES (For Idempotency)
-- Note: MySQL doesn't natively support schemas inside databases quite like SQL Server.
-- The standard practice is to use table prefixes like 'star_' for the presentation layer.
DROP VIEW IF EXISTS star_v_Revenue_KPIs;
DROP TABLE IF EXISTS star_fact_transactions;
DROP TABLE IF EXISTS star_fact_marketing_spend;
DROP TABLE IF EXISTS star_dim_customers;
DROP TABLE IF EXISTS star_dim_regions;
DROP TABLE IF EXISTS star_dim_date;

-- 2. CREATE PHYSICAL STAR SCHEMA TABLES (With Surrogate Keys)
CREATE TABLE star_dim_date (
    date_key INT PRIMARY KEY, 
    full_date DATE NOT NULL,
    calendar_year INT NOT NULL,
    calendar_quarter VARCHAR(2) NOT NULL,
    calendar_month_num INT NOT NULL,
    calendar_month_name VARCHAR(15) NOT NULL,
    fiscal_year INT NOT NULL
);

CREATE TABLE star_dim_regions (
    region_key INT AUTO_INCREMENT PRIMARY KEY, 
    region_id INT NOT NULL UNIQUE, 
    region VARCHAR(50), 
    country VARCHAR(50), 
    sales_rep VARCHAR(50), 
    market_maturity VARCHAR(20), 
    plan_revenue DECIMAL(18,2)
);

CREATE TABLE star_dim_customers (
    customer_key INT AUTO_INCREMENT PRIMARY KEY, 
    customer_id INT NOT NULL, 
    region_key INT,
    industry VARCHAR(50),
    tier VARCHAR(20),
    acquisition_date DATE,
    churn_date DATE,
    churn_flag INT,
    valid_from DATE NOT NULL,
    valid_to DATE NOT NULL,
    is_active BOOLEAN NOT NULL
);

CREATE TABLE star_fact_transactions (
    transaction_key INT AUTO_INCREMENT PRIMARY KEY,
    date_key INT NOT NULL,
    customer_key INT NOT NULL,
    region_key INT NOT NULL,
    mrr_amount DECIMAL(18,2),
    arr_amount DECIMAL(18,2) 
);

CREATE TABLE star_fact_marketing_spend (
    spend_key INT AUTO_INCREMENT PRIMARY KEY,
    date_key INT NOT NULL,
    region_key INT NOT NULL,
    channel VARCHAR(50),
    campaign_cost DECIMAL(18,2),
    leads_generated INT
);

-- 3. ETL PIPELINE: LOAD DIMENSIONS
INSERT INTO star_dim_date (date_key, full_date, calendar_year, calendar_quarter, calendar_month_num, calendar_month_name, fiscal_year)
SELECT 
    CAST(DATE_FORMAT(DateValue, '%Y%m%d') AS UNSIGNED),
    DateValue,
    YEAR(DateValue),
    CONCAT('Q', QUARTER(DateValue)),
    MONTH(DateValue),
    MONTHNAME(DateValue),
    CASE WHEN MONTH(DateValue) >= 7 THEN YEAR(DateValue) + 1 ELSE YEAR(DateValue) END 
FROM raw_dim_date;

-- LOAD dim_regions (MySQL uses INSERT ON DUPLICATE KEY UPDATE instead of MERGE)
INSERT INTO star_dim_regions (region_id, region, country, sales_rep, market_maturity, plan_revenue)
SELECT region_id, region, country, sales_rep, market_maturity, monthly_revenue_target
FROM raw_dim_regions
ON DUPLICATE KEY UPDATE 
    region = VALUES(region),
    country = VALUES(country),
    sales_rep = VALUES(sales_rep),
    market_maturity = VALUES(market_maturity),
    plan_revenue = VALUES(plan_revenue);

-- LOAD dim_customers (SCD Type 2 Simulation)
INSERT INTO star_dim_customers (customer_id, region_key, industry, tier, acquisition_date, churn_date, churn_flag, valid_from, valid_to, is_active)
SELECT 
    c.customer_id,
    r.region_key,
    c.industry,
    c.tier,
    c.acquisition_date,
    c.churn_date,
    c.churn_flag,
    c.acquisition_date AS valid_from,
    '9999-12-31' AS valid_to,
    1 AS is_active
FROM raw_dim_customers c
LEFT JOIN star_dim_regions r ON c.region_id = r.region_id
WHERE NOT EXISTS (SELECT 1 FROM star_dim_customers tgt WHERE tgt.customer_id = c.customer_id);

-- 4. ETL PIPELINE: LOAD FACTS
INSERT INTO star_fact_transactions (date_key, customer_key, region_key, mrr_amount, arr_amount)
SELECT 
    CAST(DATE_FORMAT(t.transaction_date, '%Y%m%d') AS UNSIGNED),
    c.customer_key,
    r.region_key,
    t.mrr_amount,
    (t.mrr_amount * 12) AS arr_amount
FROM raw_fact_transactions t
JOIN star_dim_regions r ON t.region_id = r.region_id
JOIN star_dim_customers c ON t.customer_id = c.customer_id 
    AND t.transaction_date >= c.valid_from 
    AND t.transaction_date < c.valid_to;

INSERT INTO star_fact_marketing_spend (date_key, region_key, channel, campaign_cost, leads_generated)
SELECT 
    CAST(DATE_FORMAT(m.spend_date, '%Y%m%d') AS UNSIGNED),
    r.region_key,
    m.channel,
    m.campaign_cost,
    m.leads_generated
FROM raw_fact_marketing_spend m
JOIN star_dim_regions r ON m.region_id = r.region_id;

-- 5. CREATE PRE-AGGREGATED ANALYTICAL VIEW
CREATE VIEW star_v_Revenue_KPIs AS
WITH MonthlyAggregates AS (
    SELECT 
        d.calendar_year,
        d.calendar_month_num,
        d.calendar_month_name,
        DATE_FORMAT(d.full_date, '%Y-%m') AS month_year,
        r.region,
        r.market_maturity,
        SUM(t.mrr_amount) AS total_mrr,
        COUNT(DISTINCT t.customer_key) AS active_customers
    FROM star_fact_transactions t
    JOIN star_dim_date d ON t.date_key = d.date_key
    JOIN star_dim_regions r ON t.region_key = r.region_key
    GROUP BY d.calendar_year, d.calendar_month_num, d.calendar_month_name, DATE_FORMAT(d.full_date, '%Y-%m'), r.region, r.market_maturity
),
MarketingAggregates AS (
    SELECT 
        DATE_FORMAT(d.full_date, '%Y-%m') AS month_year,
        r.region,
        SUM(m.campaign_cost) AS total_spend,
        SUM(m.leads_generated) AS total_leads
    FROM star_fact_marketing_spend m
    JOIN star_dim_date d ON m.date_key = d.date_key
    JOIN star_dim_regions r ON m.region_key = r.region_key
    GROUP BY DATE_FORMAT(d.full_date, '%Y-%m'), r.region
),
CustomerMovement AS (
    SELECT 
        DATE_FORMAT(c.acquisition_date, '%Y-%m') AS month_year,
        r.region,
        COUNT(*) AS new_customers_acquired
    FROM star_dim_customers c
    JOIN star_dim_regions r ON c.region_key = r.region_key
    GROUP BY DATE_FORMAT(c.acquisition_date, '%Y-%m'), r.region
),
ChurnMovement AS (
    SELECT 
        DATE_FORMAT(c.churn_date, '%Y-%m') AS month_year,
        r.region,
        COUNT(*) AS customers_churned
    FROM star_dim_customers c
    JOIN star_dim_regions r ON c.region_key = r.region_key
    WHERE c.churn_flag = 1 AND c.churn_date IS NOT NULL
    GROUP BY DATE_FORMAT(c.churn_date, '%Y-%m'), r.region
)

SELECT 
    a.month_year,
    a.region,
    a.market_maturity,
    a.total_mrr,
    a.active_customers,
    IFNULL(m.total_spend, 0) AS total_marketing_spend,
    IFNULL(c.new_customers_acquired, 0) AS new_customers,
    IFNULL(ch.customers_churned, 0) AS churned_customers,
    
    CAST(IFNULL(m.total_spend, 0) / NULLIF(c.new_customers_acquired, 0) AS DECIMAL(18,2)) AS cac,
    CAST(IFNULL(ch.customers_churned, 0) AS FLOAT) / NULLIF((a.active_customers + IFNULL(ch.customers_churned, 0)), 0) AS churn_rate,
    CAST(a.total_mrr / NULLIF(a.active_customers, 0) AS DECIMAL(18,2)) AS arpu,
    
    CAST(
        ((a.total_mrr / NULLIF(a.active_customers, 0)) * 0.80) / 
        NULLIF(CAST(IFNULL(ch.customers_churned, 0) AS FLOAT) / NULLIF((a.active_customers + IFNULL(ch.customers_churned, 0)), 0), 0)
    AS DECIMAL(18,2)) AS ltv
    
FROM MonthlyAggregates a
LEFT JOIN MarketingAggregates m ON a.month_year = m.month_year AND a.region = m.region
LEFT JOIN CustomerMovement c ON a.month_year = c.month_year AND a.region = c.region
LEFT JOIN ChurnMovement ch ON a.month_year = ch.month_year AND a.region = ch.region;

-- 6. DATA VALIDATION (Check the ETL outputs)
SELECT * FROM star_v_Revenue_KPIs ORDER BY month_year DESC, region LIMIT 15;
