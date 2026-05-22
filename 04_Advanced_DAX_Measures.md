# Step 4: Advanced DAX Measures

To be considered a "Senior" BI Developer, your DAX must be clean, highly optimized, and resilient against filter context errors. We are avoiding expensive nested iterators (SUMX inside SUMX), using variables (VAR) to cache calculations, and using DIVIDE() to prevent NaN or Infinity errors.

We are also leveraging the **Role-Playing Date Dimension** (established in Step 3) via the USERELATIONSHIP function.

To keep your Power BI model organized, create a dedicated Measure Table (e.g., _Key Measures) and paste these in.

### **1. Core Financial KPIs**

```dax
Total Revenue = 
-- The base calculation for all MRR in the current context.
SUM('fact_transactions'[mrr_amount])


Total MRR = 
-- Returns the MRR specifically for the latest date in the current filter context.
CALCULATE(
    [Total Revenue],
    LASTDATE('dim_date'[full_date])
)


ARPU = 
-- Average Revenue Per User.
VAR ActiveCustomers = DISTINCTCOUNT('fact_transactions'[customer_key])
RETURN DIVIDE([Total Revenue], ActiveCustomers)


Total Marketing Spend = 
SUM('fact_marketing_spend'[campaign_cost])


New Customers Acquired = 
-- Wakes up the inactive relationship to count customers by their ACQUISITION date.
CALCULATE(
    COUNTROWS('dim_customers'),
    USERELATIONSHIP('dim_date'[full_date], 'dim_customers'[acquisition_date])
)


CAC = 
-- Customer Acquisition Cost: How much we spend to acquire a single customer.
DIVIDE([Total Marketing Spend], [New Customers Acquired])


LTV = 
-- Customer Lifetime Value. Uses a standard 80% SaaS Gross Margin assumption.
VAR GrossMarginPct = 0.80 
RETURN DIVIDE([ARPU] * GrossMarginPct, [Churn Rate %])


LTV to CAC Ratio = 
-- The ultimate SaaS health metric. Anything > 3.0 is good. < 1.0 means we are burning money.
DIVIDE([LTV], [CAC])

```

---

### **2. Time Intelligence (Slicer-Ready)**

```dax
Revenue MTD = 
TOTALMTD([Total Revenue], 'dim_date'[full_date])


Revenue QTD = 
TOTALQTD([Total Revenue], 'dim_date'[full_date])


Revenue YTD = 
TOTALYTD([Total Revenue], 'dim_date'[full_date])


Revenue PY MTD = 
-- Prior Year Month-to-Date for direct monthly tracking
CALCULATE(
    [Revenue MTD],
    SAMEPERIODLASTYEAR('dim_date'[full_date])
)


Revenue YoY % = 
VAR CurrentRevenue = [Total Revenue]
VAR PY_Revenue = CALCULATE([Total Revenue], SAMEPERIODLASTYEAR('dim_date'[full_date]))
RETURN DIVIDE(CurrentRevenue - PY_Revenue, PY_Revenue)


Revenue Rolling 3 Month Avg = 
-- Smooths out seasonality or anomalous billing months.
VAR CurrentDate = MAX('dim_date'[full_date])
VAR Period = DATESINPERIOD('dim_date'[full_date], CurrentDate, -3, MONTH)
VAR TotalRev3Mo = CALCULATE([Total Revenue], Period)
RETURN DIVIDE(TotalRev3Mo, 3)

```

---

### **3. Churn & Retention (Advanced Cohort Logic)**

*Note: The NRR calculation below is a true senior-level measure. Instead of just dividing current revenue by past revenue (which artificially inflates NRR via newly acquired customers), it isolates the specific cohort of customers from the prior month and measures ONLY their revenue this month.*

```dax
Churned Customers Count = 
-- Wakes up the inactive relationship to count customers by their CHURN date.
CALCULATE(
    COUNTROWS('dim_customers'),
    'dim_customers'[churn_flag] = 1,
    USERELATIONSHIP('dim_date'[full_date], 'dim_customers'[churn_date])
)


Total Customers Start of Period = 
-- Looks at active billing customers in the previous month.
CALCULATE(
    DISTINCTCOUNT('fact_transactions'[customer_key]),
    PREVIOUSMONTH('dim_date'[full_date])
)


Churn Rate % = 
DIVIDE([Churned Customers Count], [Total Customers Start of Period])


Net Revenue Retention (NRR) % = 
-- TRUE NRR: Looks only at revenue retained/expanded from existing customers, ignoring NEW customers.
VAR CurrentCustomersStartOfPeriod = 
    CALCULATETABLE(
        VALUES('fact_transactions'[customer_key]),
        PREVIOUSMONTH('dim_date'[full_date])
    )
VAR StartingMRR = 
    CALCULATE([Total Revenue], PREVIOUSMONTH('dim_date'[full_date]))
VAR RetainedMRR = 
    CALCULATE([Total Revenue], CurrentCustomersStartOfPeriod)
RETURN 
    DIVIDE(RetainedMRR, StartingMRR)

```

---

### **4. Regional Opportunity Flag & Narrative Engine**

*Because the raw data dim_regions table holds a **static monthly target**, we use SUMMARIZE and SUMX below to dynamically multiply that target by the number of months in the user's filter context. (e.g., If the user selects Q1, it multiplies the monthly target by 3).*

```dax
Plan Revenue = 
-- Dynamically scales the monthly target based on how many months are selected in the date slicer.
SUMX(
    SUMMARIZE('dim_date', 'dim_date'[calendar_year], 'dim_date'[calendar_month_num]),
    CALCULATE(SUM('dim_regions'[plan_revenue]))
)


Region vs Plan Gap % = 
-- Calculates the percentage deviation from the target.
DIVIDE([Total Revenue] - [Plan Revenue], [Plan Revenue])


Underperforming Region Flag = 
-- Used as a background color filter or visual level filter in Power BI. 
-- 1 = True (Bad Performance), 0 = False.
IF([Region vs Plan Gap %] < -0.10, 1, 0)


Dynamic Narrative Insight = 
-- Generates a human-readable text string to act as the "smart title" on the Executive Dashboard.
VAR WorstRegion = 
    TOPN(1, VALUES('dim_regions'[region]), [Region vs Plan Gap %], ASC)
VAR GapPct = 
    CALCULATE([Region vs Plan Gap %], WorstRegion)
VAR MissedRevenue = 
    CALCULATE([Plan Revenue] - [Total Revenue], WorstRegion)
VAR AnnualizedMiss = MissedRevenue * 12
RETURN 
    IF(
        ISBLANK(GapPct),
        "Select a region or date to view insights.",
        "🚨 CRITICAL INSIGHT: " & WorstRegion & " is severely underperforming, sitting " & 
        FORMAT(ABS(GapPct), "0.0%") & " below plan. Recovering this single region to baseline targets represents a " & 
        FORMAT(AnnualizedMiss, "$#,,.0K") & " annual revenue opportunity."
    )

```

### **Formatting Best Practices in Power BI**

Once these measures are created:

1. Click on Total Revenue, Total MRR, CAC, LTV, Plan Revenue and format them as **Currency ($)**.
2. Click on LTV to CAC Ratio and format it as a **Decimal Number** with 1 decimal place.
3. Click on Revenue YoY %, Churn Rate %, Net Revenue Retention (NRR) %, and Region vs Plan Gap % and format them as **Percentage (%)** with 1 decimal place.
