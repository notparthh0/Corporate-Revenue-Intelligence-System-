# 📊 Corporate Revenue Intelligence & Cohort Analysis

![Power BI](https://img.shields.io/badge/Power_BI-F2C811?style=for-the-badge&logo=powerbi&logoColor=black)
![MySQL](https://img.shields.io/badge/MySQL-4479A1?style=for-the-badge&logo=mysql&logoColor=white)
![DAX](https://img.shields.io/badge/DAX-005C84?style=for-the-badge)
![Data Modeling](https://img.shields.io/badge/Kimball_Star_Schema-4CAF50?style=for-the-badge)

## 📌 Project Overview
An end-to-end Data Engineering and Business Intelligence project analyzing a simulated B2B SaaS company. This project involved generating raw synthetic operational data in MySQL, engineering a Kimball Star Schema data warehouse, and developing an enterprise-grade Power BI dashboard to analyze Annual Recurring Revenue (ARR), Customer Acquisition Cost (CAC), and Cohort Churn.

---

## 🏗️ Data Architecture (Kimball Star Schema)
Engineered a robust data model from scratch, handling role-playing date dimensions and resolving complex ambiguous filtering paths.

![Data Model](dashboard_screenshot_4.png)

---

## 📈 Dashboard Pages

### 1. Executive Summary
Provides a high-level overview of core business KPIs ($15M+ ARR). Uncovered a critical 15% revenue deficit in "Emerging" markets.
![Executive Summary](dashboard_screenshot_1.png)

### 2. Customer Investigation
Deep-dive cohort analysis into customer health. Identified that specific product tiers in LATAM/APAC experienced a 38% churn rate, masking overall growth.
![Customer Investigation](dashboard_screenshot_2.png)

### 3. Marketing ROI
Root-cause analysis investigating skyrocketing Customer Acquisition Costs. Identified inefficient marketing spend in specific campaigns failing to deliver proportional leads.
![Marketing ROI](dashboard_screenshot_3.png)

---

## 🛠️ Technical Implementation Details

### Data Engineering (SQL)
- Wrote raw SQL scripts to generate 24+ months of realistic SaaS lifecycle events (Acquisition, Billing, Churn) using randomized distribution functions.
- Modeled the raw data into a central `fact_transactions` table with conformed dimensions (`dim_customers`, `dim_regions`, `dim_date`).

### Advanced Power BI (DAX)
- Overcame role-playing dimension limitations using `USERELATIONSHIP` to independently track customer acquisition vs. churn dates against a single Date table.
- Resolved ambiguous filter paths between Regions and Transactions using `CROSSFILTER` logic.
- Implemented dynamic time-intelligence measures for Period-over-Period metric tracking.

---
*Created by Parth for MS Data Engineering Portfolio.*
