# 📊 Enterprise SaaS Revenue Intelligence & Cohort Analysis

**Author:** [Your Name]

**Role:** Senior Business Intelligence Architect

**Domain:** B2B SaaS, Revenue Operations (RevOps), Marketing Analytics

## 🎯 The Business Problem

A mid-stage B2B SaaS company was missing annualized revenue targets despite steadily increasing their global marketing budget. Leadership lacked granular visibility into regional unit economics (CAC, LTV, and true NRR). This system was engineered to uncover the root cause: an undetected inefficiency where "Emerging" markets were actively eroding corporate profitability through high churn and ballooning acquisition costs, masking the healthy growth of core markets.

## 🛠️ Tech Stack & Methodologies

* **Database Engine:** Microsoft SQL Server (T-SQL)
* **Data Engineering:** CTEs, Window Functions, View Materialization, Safe-Division Logic
* **Data Modeling:** Kimball Star Schema, Surrogate Keys, Role-Playing Dimensions, SCD Type 1 & Type 2 tracking
* **BI & Analytics:** Power BI Desktop (Import Mode / VertiPaq Engine)
* **Advanced DAX:** Dynamic Time-Intelligence, Cohort-based NRR, Disconnected Tables, Advanced Context Transition

## 🏗️ Data Architecture Diagram

```text
[Raw Operational Data]      [Data Warehouse Layer]               [Semantic & UI Layer]
(Simulated CRM/Billing)     (T-SQL ETL & Star Schema)            (Power BI & DAX Engine)

  +---------------+          +--------------------+               +------------------+
  |               |          |                    |               |                  |
  | raw_customers |---+      | star.dim_customers |<---(1)    (*) |  Executive UI    |
  |               |   |      | (SCD Type 2 Track) |      |        |   & Narrative    |
  +---------------+   |      |                    |      |        +------------------+
                      |      +--------------------+      |                 ^
  +---------------+   |                                  |                 |
  |               |   +====> +--------------------+      |        +------------------+
  | raw_regions   |========> | star.dim_regions   |<---(1)    (*) |                  |
  |               |   +====> | (SCD Type 1 Track) |      +--------|   DAX Measure    |
  +---------------+   |      |                    |      |        |   Engine &       |
                      |      +--------------------+      |        |   Time Intel     |
  +---------------+   |                                  |        |                  |
  |               |   |      +--------------------+      |        +------------------+
  | raw_txns      |---+      | star.fact_txns     |--(*) +                 ^
  |               |   +====> | (MRR / ARR Grain)  |                        |
  +---------------+   |      +--------------------+                        |
                      |                                                    |
  +---------------+   |      +--------------------+               +------------------+
  |               |   |      | star.fact_spend    |--(*) +        |                  |
  | raw_marketing |---+      | (Campaign Grain)   |      |        | Import Mode      |
  |               |          +--------------------+      |        | VertiPaq Cache   |
  +---------------+                                      |        |                  |
                             +--------------------+      |        +------------------+
                             | star.dim_date      |<---(1)    (*)          
                             | (Role-Playing Dim) |
                             +--------------------+

```

## 💡 Key Business Insights Discovered

* **The 15%+ Revenue Deficit:** While North America and EMEA exceeded sales targets by ~4%, "Emerging" markets (APAC and LATAM) consistently missed corporate plan targets by 15% to 18%.
* **The CAC vs. LTV Disconnect:** A scatter-quadrant analysis revealed that in APAC/LATAM, the business was spending 25% more to acquire customers, yet those specific cohorts experienced a 38% churn rate within their first 6 months.
* **Actionable ROI:** By pausing inefficient 'spray-and-pray' marketing channels in LATAM and APAC and reallocating 50% of that spend to targeted Customer Success (anti-churn) initiatives, the business can recover an estimated **$1.2M in annualized recurring revenue (ARR)** and restore an LTV:CAC ratio above 3.0.

## 🚀 What I Would Do Next (Phase 2)

If deployed in a live production environment, my immediate next steps to scale this architecture would be:

1. **Machine Learning Forecasting:** Integrate Python scripts into the Power BI semantic model using Prophet to provide automated 12-month MRR forecasting based on historical cohort decay curves.
2. **Real-Time Streaming:** Move transaction data to a Power BI Push Dataset via the Power BI REST API to provide sales teams with a real-time, intra-day MTD sales leaderboard.
3. **Automated Data Activator Alerts:** Configure Power BI Data Activator to trigger a webhook and Microsoft Teams ping to Regional VP's the exact moment their Region vs Plan Gap % drops below a -10% threshold.

## 💻 How to Run This Project Locally

To test the SQL ETL and view the Power BI model on your local machine:

**Prerequisites:**

* SQL Server (LocalDB or full Developer instance)
* SQL Server Management Studio (SSMS) or Azure Data Studio
* Power BI Desktop (Latest Version)

**Step-by-Step Instructions:**

1. **Generate the Data:** Open SSMS, create a new query, and execute the 01_Data_Generation.sql script. This will create the SaaS_Revenue_Intelligence database, build the raw tables, and inject 24 months of synthetic SaaS billing and marketing data.
2. **Build the Star Schema:** Open a new query window and run 02_ETL_and_Star_Schema.sql. This generates the star schema, populates the Dimension and Fact tables using Surrogate Keys, and builds the analytical KPI view.
3. **Load the BI Model:**
* Open Power BI Desktop.
* Click **Get Data -> SQL Server**.
* Enter your local server name (e.g., localhost or .\SQLEXPRESS) and database SaaS_Revenue_Intelligence.
* Select all tables under the star schema. Load the data using **Import Mode**.


4. **Configure the Model:** Navigate to the Model View in Power BI. Connect the Fact tables to the Dimension tables in a 1-to-Many, single-direction filter flow. Set up the active and inactive relationships for dim_date as specified in the model blueprint.
5. **Create Measures & Visuals:** Implement the provided DAX measures to enable Time Intelligence, NRR, and dynamic narrative generation, then map them to the 3-page UI layout.
