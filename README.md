# Data Wrangling & Visual Analytics: Power BI and SQL

Two end-to-end analytics projects from the DCU module **BAA1117 Data Wrangling & Visual Analytics** (Autumn 2026). Each one takes raw business data, cleans and models it, analyses it, and presents the findings to senior management as an interactive dashboard.

| Project | Tools | Data |
|---|---|---|
| [1. Gaming Sales Performance Review](#1-gaming-sales-performance-review-2024-2026) | Power BI, Power Query, DAX | 2,445 sales transactions, 12 titles, 6 publishers |
| [2. Sales History SQL Analysis](#2-sales-history-sql-analysis-2019-2022) | Oracle SQL, Excel, Power BI | 918,843 transactions from the Oracle SH schema |

---

## 1. Gaming Sales Performance Review, 2024–2026

**Business question:** revenue is softening, so where do revenue and profit come from, and does discounting actually drive sales?

**What I did**
- Loaded three source tables (sales, games, publishers) into Power BI and cleaned them in **Power Query**: removed 30 duplicate transactions and 55 rows with no quantity, and treated placeholder user scores (99) as missing.
- Built a **star schema**, with sales as the fact table and games, publishers and a date table as dimensions.
- Wrote **DAX** measures for revenue, cost, profit and margin.
- Designed a five-page dashboard (homepage, Overview, Trends & Markets, Products & Profitability, Pricing & Customers) with synchronised slicers and cross-filtering.

**Key findings**
- $3.17M revenue at a 64.2% gross margin, but H1 2026 revenue was 9.0% below H1 2025.
- The decline is concentrated in North America (−20.9%) and Europe (−16.6%), while Asia-Pacific grew 12.1%.
- Deeper discounts sold no more units per order, but cut margin from 67.2% to 60.6%.

![Homepage](images/gaming-sales/homepage.png)
![Overview](images/gaming-sales/overview.png)
![Trends & Markets](images/gaming-sales/trends-markets.png)
![Products & Profitability](images/gaming-sales/products-profitability.png)
![Pricing & Customers](images/gaming-sales/pricing-customers.png)

<details>
<summary>Power Query cleaning steps</summary>

![Sales query](images/gaming-sales/power-query-sales.png)
![Games query](images/gaming-sales/power-query-games.png)
![Publishers query](images/gaming-sales/power-query-publishers.png)

</details>

---

## 2. Sales History SQL Analysis, 2019–2022

**Business question:** revenue hit a record $28.1M in 2022, so is that growth profitable, and what is driving it?

**What I did**
- Wrote **18 SQL queries** against the Oracle Sales History (SH) star schema on FreeSQL, each answering a specific business question.
- Used multi-table joins (including a four-key join to `COSTS` for profit), aggregation, and **window functions**: `LAG` for year-on-year growth, `RANK` for product rankings and `NTILE` for customer deciles.
- Exported the results to Excel and built a five-page Power BI dashboard where every chart title states its finding.

**Key findings**
- Revenue grew 17% from 2019 to 2022, but profit grew only 3%: transactions rose 45% while the average sale fell 19.5%.
- Sales are shifting from Direct Sales (share down from 65% to 48%) to the lower-margin Internet and Partner channels.
- Promotions produced larger, more profitable sales but were used on only 3% of transactions.

**SQL files**
- [`sql/sales_history_analysis.sql`](sql/sales_history_analysis.sql): the full set of analysis queries
- [`sql/live_demo_worksheet.sql`](sql/live_demo_worksheet.sql): the worksheet used for the recorded live demo

![Homepage](images/sales-history/homepage.png)
![Overview](images/sales-history/overview.png)
![Channels](images/sales-history/channels.png)
![Products](images/sales-history/products.png)
![Customers](images/sales-history/customers.png)

---

### Power BI files
The `.pbix` files are in [`powerbi/`](powerbi/). Open them in Power BI Desktop to explore the dashboards.

*Seán Keenan · BSc Digital Business & Innovation, Dublin City University*
