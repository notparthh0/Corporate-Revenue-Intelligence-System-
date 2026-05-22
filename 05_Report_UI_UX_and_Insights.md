# Step 5: Report UI/UX & Insight Narrative

As a Senior BI Architect, your dashboard cannot just be a "data dump." It must guide the executive through a logical journey: **The Hook** (Page 1: What is the problem?), **The Investigation** (Page 2: Where exactly is the problem?), and **The Root Cause** (Page 3: Why is it happening?).

Here is the exact blueprint to construct the 3-page Power BI report.

### **Global UI/UX Setup**

* **Theme:** Use a clean, corporate theme (e.g., dark blue/grey headers, light grey background, high-contrast categorical colors like Teal for Mature Markets and Orange for Emerging Markets).
* **Canvas Settings:** 16:9 ratio.
* **Navigation:** Create a persistent left-hand navigation pane using Power BI "Page Navigator" buttons.

---

### **Page 1: Executive Summary (The "Hook")**

*The goal of this page is to immediately highlight that while overall top-line revenue looks okay, there is a massive inefficiency bleeding money in specific regions.*

**1. Slicer Panel (Top Right)**

* **Fields:** dim_date[calendar_year], dim_date[calendar_quarter] (Format as Dropdowns or Horizontal Buttons).

**2. Dynamic Narrative (Top Center - The "Smart Headline")**

* **Visual Type:** Card (New) or Multi-row Card.
* **Field:** [_Key Measures][Dynamic Narrative Insight]
* **UI Polish:** Remove the visual background, make the text bold, size 14, and font color dark red/grey. This ensures the first thing the executive reads is the $1.2M revenue gap.

**3. Primary KPI Banner (Top Row)**

* **Visual Type:** 4 individual Card visuals.
* **Fields:** [Revenue YTD], [Churn Rate %], [CAC], [LTV to CAC Ratio]
* **Conditional Formatting:**
* [LTV to CAC Ratio]: Font turns **Red** if value < 3.0 (SaaS standard), **Green** if >= 3.0.
* [Region vs Plan Gap %]: Font turns **Red** if < 0.



**4. Revenue vs Plan by Month (Bottom Left - 60% Width)**

* **Visual Type:** Line Chart.
* **X-Axis:** dim_date[month_year] (Ensure it is sorted chronologically, not alphabetically).
* **Y-Axis:** [Total Revenue] (Solid Line, Blue), [Plan Revenue] (Dashed Line, Grey).
* **Insight:** This will visually show revenue tracking perfectly with the plan until mid-2022, where actuals start to consistently dip below the dashed line.

**5. Top Under-performing Regions (Bottom Right - 40% Width)**

* **Visual Type:** Clustered Bar Chart.
* **Y-Axis:** dim_regions[region].
* **X-Axis:** [Region vs Plan Gap %].
* **Visual Level Filter:** Drag [Underperforming Region Flag] to the filter pane for this visual and set it to is 1.
* **UI Polish:** Turn on Data Labels (e.g., "-18.5%"). This explicitly names APAC and LATAM as the culprits.

---

### **Page 2: Regional Deep Dive (The "Investigation")**

*The goal here is to allow the VP of Sales to drill down into LATAM and APAC to see exactly which reps and product tiers are failing.*

**1. Page Setup: Drillthrough**

* Go to the Page settings for Page 2. Drag dim_regions[region] into the **Drillthrough** well. Now, users can right-click "APAC" on Page 1 and jump directly to Page 2 filtered for APAC.

**2. Regional Performance Matrix (Top Half - 100% Width)**

* **Visual Type:** Matrix.
* **Rows:** dim_regions[market_maturity] -> dim_regions[region] -> dim_regions[sales_rep].
* **Columns:** [Total Revenue], [Region vs Plan Gap %], [Churn Rate %], [CAC], [LTV].
* **UI Polish:** Apply Background Color Conditional Formatting to the [Churn Rate %] column (Light Red for higher values). When expanded, this matrix proves that Emerging markets have nearly double the churn rate.

**3. CAC vs LTV Quadrant Analysis (Bottom Left - 50% Width)**

* **Visual Type:** Scatter Chart.
* **X-Axis:** [CAC]
* **Y-Axis:** [LTV]
* **Values:** dim_regions[region]
* **Legend:** dim_regions[market_maturity]
* **Size:** [Total Revenue]
* **Analytics Pane Additions:** Add an X-Axis Constant Line (Median CAC) and a Y-Axis Constant Line (Median LTV).
* **Insight:** This creates a visual 4-box matrix. Mature markets (NA, EMEA) will cluster in the top-left (Low Cost, High Value). Emerging markets (APAC, LATAM) will isolate in the bottom-right (High Cost, Low Value).

**4. Revenue Decomposition Tree (Bottom Right - 50% Width)**

* **Visual Type:** Decomposition Tree.
* **Analyze:** [Total Revenue]
* **Explain By:** dim_regions[market_maturity] -> dim_regions[region] -> dim_customers[industry] -> fact_transactions[product_tier].
* **Interaction:** Executive clicks "Emerging" -> clicks "LATAM" -> clicks "Tech". The tree dynamically splits, showing that "Pro" tier tech customers in LATAM are the specific segment bleeding the most MRR.

---

### **Page 3: Time Intelligence & Trends (The "Root Cause")**

*The goal is to prove to Marketing and Finance *why* this is happening: we are spending heavily to acquire bad-fit customers.*

**1. Slicer Panel (Left side)**

* **Fields:** dim_regions[region], dim_customers[tier].

**2. Monthly MRR Waterfall (Top - 100% Width)**

* **Visual Type:** Waterfall Chart.
* **Category (X-Axis):** dim_date[month_year].
* **Y-Axis:** [Total Revenue].
* **Breakdown:** dim_regions[market_maturity].
* **Insight:** Looking at month-over-month steps, the green "Increases" will largely belong to Mature markets, while the red "Decreases" (driven by our churn engine in the SQL script) will consistently show Emerging markets pulling total MRR down.

**3. Actual vs PY vs Plan Trend (Bottom Left - 50% Width)**

* **Visual Type:** Line and Stacked Column Chart.
* **X-Axis:** dim_date[month_year].
* **Column Y-Axis:** [Total Revenue], [Revenue PY MTD] (Prior Year).
* **Line Y-Axis:** [Plan Revenue].
* **Insight:** Shows the growing divergence over the 24 months. Last year, the actuals and plan were tight. This year, the gap widens every month.

**4. The "Smoking Gun" Chart: Spend vs CAC (Bottom Right - 50% Width)**

* **Visual Type:** Line and Stacked Column Chart.
* **X-Axis:** dim_date[month_year].
* **Column Y-Axis:** [Total Marketing Spend].
* **Line Y-Axis:** [CAC].
* **Insight:** When filtered to APAC/LATAM, this chart shows Marketing Spend steadily increasing over 24 months, while the Line (CAC) spikes violently upwards. It visually confirms the story: **"We are pouring more marketing budget into regions that are getting progressively harder and more expensive to acquire customers in, only for them to churn 3 months later."**
