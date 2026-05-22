# Step 3: Power BI Data Model Blueprint

When presenting a portfolio project or interviewing for a Senior BI Developer role, your data model is where you prove you understand enterprise architecture. A messy "spaghetti" model shows a beginner; a strict, cleanly connected Kimball Star Schema shows a professional.

Here is the exact architectural blueprint to build in Power BI Desktop after importing your tables.

### **1. Storage Mode Strategy**

* **Mode:** **100% Import Mode**.
* **Architectural Justification:** For this B2B SaaS scenario (which typically deals in millions, not billions, of rows), Import Mode is the absolute right choice. It pushes the data into the VertiPaq engine, granting sub-second dashboard performance, extreme data compression, and full support for advanced DAX Time Intelligence functions (which DirectQuery limits).
* *Note on v_Revenue_KPIs:* While we built an aggregated view in SQL, the core Power BI model will rely on the atomic Star Schema tables (fact_... and dim_...). The atomic tables give us the flexibility to drill down into the Decomposition Tree (Page 2 of our UI).

### **2. Table Relationships, Cardinality & Cross-Filtering**

Bi-directional filtering is **strictly disabled** across the entire model. Relying on bi-directional cross-filtering is a common rookie mistake that leads to ambiguous filter paths and severe performance degradation. We force a single-direction waterfall from Dimensions (1) down to Facts (*).

**Fact Table: fact_transactions**

* dim_date[date_key] **(1) — (*) Active —>** fact_transactions[date_key]
* dim_regions[region_key] **(1) — (*) Active —>** fact_transactions[region_key]
* dim_customers[customer_key] **(1) — (*) Active —>** fact_transactions[customer_key]

**Fact Table: fact_marketing_spend**

* dim_date[date_key] **(1) — (*) Active —>** fact_marketing_spend[date_key]
* dim_regions[region_key] **(1) — (*) Active —>** fact_marketing_spend[region_key]

**Dimension to Dimension (The "Snowflake" Exception)**

* dim_regions[region_key] **(1) — (*) Active —>** dim_customers[region_key]
* *Why?* Customers belong to regions. By creating this relationship, filtering a region (e.g., "APAC") will automatically filter the customer list, which in turn flows down to filter transactions.

### **3. Role-Playing Date Dimension Strategy**

Handling dates incorrectly is the #1 reason Power BI models fail. We have three distinct date contexts in this business process:

1. When did the transaction happen? (transaction_date via date_key)
2. When was the customer acquired? (acquisition_date)
3. When did the customer churn? (churn_date)

Instead of cluttering the model with three separate date tables (dim_transaction_date, dim_acquisition_date, dim_churn_date), we will use a **Role-Playing Date Dimension**.

* **Active Relationship:** dim_date[full_date] filters fact_transactions (via date_key). This means standard measures like [Total Revenue] default to the transaction month.
* **Inactive Relationship 1:** dim_date[full_date] to dim_customers[acquisition_date]. (Dotted line in Power BI).
* **Inactive Relationship 2:** dim_date[full_date] to dim_customers[churn_date]. (Dotted line in Power BI).

*How we use it:* In Step 4, we will use the DAX function USERELATIONSHIP() to temporarily wake up these inactive relationships when calculating metrics like **New Customers Acquired** or **Churned Customers Count**.

### **4. Entity Relationship Diagram (ASCII Blueprint)**

*This is exactly how your Model View should look in Power BI Desktop:*

```text
                  +-----------------------+
                  |       dim_date        |
                  +-----------------------+
                  | PK: date_key          |
                  | full_date             |
                  | calendar_year         |
                  | calendar_month_num    |
                  +-----------------------+
                     |    |    |
   [Active: date_key]|    |    |[Inactive: churn_date]
                     |    |    |
                     |    |    +[Inactive: acquisition_date]
                     |    |
                     |    +-------------------------+
                     |                              |
                     v (*)                          v (*)
+-----------------------------+       +------------------------------+
|     fact_transactions       |       |    fact_marketing_spend      |
+-----------------------------+       +------------------------------+
| FK: date_key                |       | FK: date_key                 |
| FK: customer_key            |       | FK: region_key               |
| FK: region_key              |       | channel                      |
| mrr_amount                  |       | campaign_cost                |
| arr_amount                  |       | leads_generated              |
+-----------------------------+       +------------------------------+
            ^         ^                             ^
            | (*)     | (*)                         | (*)
            |         +--------------+              |
            | (1)                    | (1)          | (1)
+-------------------------+   +------------------------------+
|      dim_customers      |   |         dim_regions          |
+-------------------------+   +------------------------------+
| PK: customer_key        |   | PK: region_key               |
| FK: region_key          |   | region_id                    |
| industry                |   | tier                   |
| tier                    |   | market_maturity              |
| acquisition_date        |   | plan_revenue                 |
| churn_date              |   +------------------------------+
| churn_flag              |                 | (1)
+-------------------------+                 |
            ^                               |
            | (*)                           |
            +-------------------------------+
```

### **5. Model Optimization Checklist (Before Writing DAX)**

To make this a true "Senior-level" model, you must apply these settings in Power BI before moving to Step 4:

1. **Mark dim_date as the official Date Table:** Right-click dim_date -> Mark as Date Table -> Select full_date. (This is mandatory for DAX Time Intelligence to function properly).
2. **Hide Foreign Keys:** Hide date_key, customer_key, and region_key in all Fact tables. Users should only filter using the Dimension tables.
3. **Turn off Auto Date/Time:** Go to File > Options > Data Load > Uncheck "Auto Date/Time". This removes the bloated, hidden, auto-generated date hierarchies Power BI makes, reducing your file size by up to 30%.
4. **Format Columns:** Pre-format mrr_amount, arr_amount, campaign_cost, and plan_revenue as Currency ($) with zero decimal places to save time on the reporting layer.
