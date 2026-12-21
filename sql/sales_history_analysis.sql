-- =====================================================================
-- Sales History (SH) performance analysis, 2019-2022
-- Oracle SQL, run on FreeSQL against the Oracle SH sample schema
-- Author: Seán Keenan, BAA1117 Data Wrangling & Visual Analytics, DCU
-- =====================================================================


-- Q0. Database overview: size and date range of the sales table
SELECT COUNT(*)                     AS sales_rows,
       MIN(time_id)                 AS first_sale,
       MAX(time_id)                 AS last_sale,
       ROUND(SUM(amount_sold), 0)   AS total_revenue,
       SUM(quantity_sold)           AS total_units,
       COUNT(DISTINCT cust_id)      AS customers,
       COUNT(DISTINCT prod_id)      AS products
FROM   sh.sales;


-- Q1. Revenue and transactions by year
SELECT t.calendar_year,
       ROUND(SUM(s.amount_sold), 0)             AS revenue,
       SUM(s.quantity_sold)                     AS units,
       COUNT(*)                                 AS transactions,
       ROUND(SUM(s.amount_sold) / COUNT(*), 2)  AS avg_sale_value
FROM   sh.sales s
JOIN   sh.times t ON s.time_id = t.time_id
GROUP  BY t.calendar_year
ORDER  BY t.calendar_year;


-- Q2. Monthly revenue (for the trend line and seasonality)
SELECT t.calendar_year,
       t.calendar_month_number,
       ROUND(SUM(s.amount_sold), 0) AS revenue
FROM   sh.sales s
JOIN   sh.times t ON s.time_id = t.time_id
GROUP  BY t.calendar_year, t.calendar_month_number
ORDER  BY t.calendar_year, t.calendar_month_number;


-- Q3. Revenue by sales channel and year
SELECT ch.channel_desc,
       t.calendar_year,
       ROUND(SUM(s.amount_sold), 0) AS revenue,
       COUNT(*)                     AS transactions
FROM   sh.sales s
JOIN   sh.channels ch ON s.channel_id = ch.channel_id
JOIN   sh.times t     ON s.time_id    = t.time_id
GROUP  BY ch.channel_desc, t.calendar_year
ORDER  BY ch.channel_desc, t.calendar_year;


-- Q4. Revenue by product category and year, with year-on-year growth
--     (uses the LAG window function)
SELECT prod_category,
       calendar_year,
       revenue,
       ROUND(100 * (revenue - LAG(revenue) OVER (PARTITION BY prod_category ORDER BY calendar_year))
                 / LAG(revenue) OVER (PARTITION BY prod_category ORDER BY calendar_year), 1) AS yoy_growth_pct
FROM (
    SELECT p.prod_category,
           t.calendar_year,
           ROUND(SUM(s.amount_sold), 0) AS revenue
    FROM   sh.sales s
    JOIN   sh.products p ON s.prod_id = p.prod_id
    JOIN   sh.times t    ON s.time_id = t.time_id
    GROUP  BY p.prod_category, t.calendar_year
)
ORDER  BY prod_category, calendar_year;


-- Q5. Profit and margin by product category
--     (joins COSTS to get unit cost for each sale)
SELECT p.prod_category,
       ROUND(SUM(s.amount_sold), 0)                                   AS revenue,
       ROUND(SUM(s.amount_sold - s.quantity_sold * c.unit_cost), 0)   AS profit,
       ROUND(100 * SUM(s.amount_sold - s.quantity_sold * c.unit_cost)
                 / SUM(s.amount_sold), 1)                             AS margin_pct
FROM   sh.sales s
JOIN   sh.costs c    ON  s.prod_id    = c.prod_id
                     AND s.time_id    = c.time_id
                     AND s.channel_id = c.channel_id
                     AND s.promo_id   = c.promo_id
JOIN   sh.products p ON  s.prod_id    = p.prod_id
GROUP  BY p.prod_category
ORDER  BY revenue DESC;


-- Q6. Profit margin by channel
SELECT ch.channel_desc,
       ROUND(SUM(s.amount_sold), 0)                                   AS revenue,
       ROUND(SUM(s.amount_sold - s.quantity_sold * c.unit_cost), 0)   AS profit,
       ROUND(100 * SUM(s.amount_sold - s.quantity_sold * c.unit_cost)
                 / SUM(s.amount_sold), 1)                             AS margin_pct
FROM   sh.sales s
JOIN   sh.costs c     ON  s.prod_id    = c.prod_id
                      AND s.time_id    = c.time_id
                      AND s.channel_id = c.channel_id
                      AND s.promo_id   = c.promo_id
JOIN   sh.channels ch ON  s.channel_id = ch.channel_id
GROUP  BY ch.channel_desc
ORDER  BY revenue DESC;


-- Q7. Top 10 products by revenue, with margin
SELECT *
FROM (
    SELECT p.prod_name,
           p.prod_category,
           ROUND(SUM(s.amount_sold), 0)                                   AS revenue,
           SUM(s.quantity_sold)                                           AS units,
           ROUND(100 * SUM(s.amount_sold - s.quantity_sold * c.unit_cost)
                     / SUM(s.amount_sold), 1)                             AS margin_pct,
           RANK() OVER (ORDER BY SUM(s.amount_sold) DESC)                 AS revenue_rank
    FROM   sh.sales s
    JOIN   sh.costs c    ON  s.prod_id    = c.prod_id
                         AND s.time_id    = c.time_id
                         AND s.channel_id = c.channel_id
                         AND s.promo_id   = c.promo_id
    JOIN   sh.products p ON  s.prod_id    = p.prod_id
    GROUP  BY p.prod_name, p.prod_category
)
WHERE  revenue_rank <= 10
ORDER  BY revenue_rank;


-- Q8. Revenue by region and country (customer location)
SELECT co.country_region,
       co.country_name,
       ROUND(SUM(s.amount_sold), 0)   AS revenue,
       COUNT(DISTINCT s.cust_id)      AS customers,
       ROUND(SUM(s.amount_sold) / COUNT(DISTINCT s.cust_id), 0) AS revenue_per_customer
FROM   sh.sales s
JOIN   sh.customers cu ON s.cust_id     = cu.cust_id
JOIN   sh.countries co ON cu.country_id = co.country_id
GROUP  BY co.country_region, co.country_name
ORDER  BY revenue DESC;


-- Q9. Promotions: does running a promotion change sale size and margin?
SELECT pr.promo_category,
       COUNT(*)                                                       AS transactions,
       ROUND(SUM(s.amount_sold), 0)                                   AS revenue,
       ROUND(AVG(s.amount_sold), 2)                                   AS avg_sale_value,
       ROUND(100 * SUM(s.amount_sold - s.quantity_sold * c.unit_cost)
                 / SUM(s.amount_sold), 1)                             AS margin_pct
FROM   sh.sales s
JOIN   sh.promotions pr ON s.promo_id = pr.promo_id
JOIN   sh.costs c       ON  s.prod_id    = c.prod_id
                        AND s.time_id    = c.time_id
                        AND s.channel_id = c.channel_id
                        AND s.promo_id   = c.promo_id
GROUP  BY pr.promo_category
ORDER  BY revenue DESC;


-- Q10. Customer demographics: revenue by gender and income level
SELECT cu.cust_gender,
       cu.cust_income_level,
       COUNT(DISTINCT s.cust_id)                                AS customers,
       ROUND(SUM(s.amount_sold), 0)                             AS revenue,
       ROUND(SUM(s.amount_sold) / COUNT(DISTINCT s.cust_id), 0) AS revenue_per_customer
FROM   sh.sales s
JOIN   sh.customers cu ON s.cust_id = cu.cust_id
GROUP  BY cu.cust_gender, cu.cust_income_level
ORDER  BY cu.cust_income_level, cu.cust_gender;


-- Q11. Customer age bands (age in 2022, the year of the last sale in the data)
SELECT age_band,
       COUNT(DISTINCT cust_id)                                AS customers,
       ROUND(SUM(amount_sold), 0)                             AS revenue,
       ROUND(SUM(amount_sold) / COUNT(DISTINCT cust_id), 0)   AS revenue_per_customer
FROM (
    SELECT s.cust_id,
           s.amount_sold,
           CASE
             WHEN (SELECT EXTRACT(YEAR FROM MAX(time_id)) FROM sh.sales) - cu.cust_year_of_birth < 30 THEN '1. Under 30'
             WHEN (SELECT EXTRACT(YEAR FROM MAX(time_id)) FROM sh.sales) - cu.cust_year_of_birth < 45 THEN '2. 30-44'
             WHEN (SELECT EXTRACT(YEAR FROM MAX(time_id)) FROM sh.sales) - cu.cust_year_of_birth < 60 THEN '3. 45-59'
             ELSE '4. 60+'
           END AS age_band
    FROM   sh.sales s
    JOIN   sh.customers cu ON s.cust_id = cu.cust_id
)
GROUP  BY age_band
ORDER  BY age_band;


-- Q12. Customer concentration: share of revenue from each 10% of customers
--      (uses the NTILE window function)
SELECT decile,
       COUNT(*)                                                    AS customers,
       ROUND(SUM(cust_revenue), 0)                                 AS revenue,
       ROUND(100 * SUM(cust_revenue) / SUM(SUM(cust_revenue)) OVER (), 1) AS revenue_share_pct
FROM (
    SELECT cust_id,
           SUM(amount_sold)                                   AS cust_revenue,
           NTILE(10) OVER (ORDER BY SUM(amount_sold) DESC)    AS decile
    FROM   sh.sales
    GROUP  BY cust_id
)
GROUP  BY decile
ORDER  BY decile;


-- Q13. Day-of-week pattern
SELECT t.day_number_in_week,
       t.day_name,
       ROUND(SUM(s.amount_sold), 0) AS revenue,
       COUNT(*)                     AS transactions
FROM   sh.sales s
JOIN   sh.times t ON s.time_id = t.time_id
GROUP  BY t.day_number_in_week, t.day_name
ORDER  BY t.day_number_in_week;


-- Q14. Average selling price by category and year
SELECT p.prod_category,
       t.calendar_year,
       ROUND(SUM(s.amount_sold) / SUM(s.quantity_sold), 2) AS avg_price,
       SUM(s.quantity_sold)                                AS units
FROM   sh.sales s
JOIN   sh.products p ON s.prod_id = p.prod_id
JOIN   sh.times t    ON s.time_id = t.time_id
GROUP  BY p.prod_category, t.calendar_year
ORDER  BY p.prod_category, t.calendar_year;


-- Q15. Internet revenue by category and year
SELECT p.prod_category,
       t.calendar_year,
       ROUND(SUM(s.amount_sold), 0) AS internet_revenue
FROM   sh.sales s
JOIN   sh.channels ch ON s.channel_id = ch.channel_id
JOIN   sh.products p  ON s.prod_id    = p.prod_id
JOIN   sh.times t     ON s.time_id    = t.time_id
WHERE  ch.channel_desc = 'Internet'
GROUP  BY p.prod_category, t.calendar_year
ORDER  BY p.prod_category, t.calendar_year;


-- Q16. Profit and margin by year (four-key join to COSTS)
SELECT t.calendar_year,
       ROUND(SUM(s.amount_sold), 0)                                   AS revenue,
       ROUND(SUM(s.amount_sold - s.quantity_sold * c.unit_cost), 0)   AS profit,
       ROUND(100 * SUM(s.amount_sold - s.quantity_sold * c.unit_cost)
                 / SUM(s.amount_sold), 1)                             AS margin_pct
FROM   sh.sales s
JOIN   sh.costs c ON  s.prod_id    = c.prod_id
                  AND s.time_id    = c.time_id
                  AND s.channel_id = c.channel_id
                  AND s.promo_id   = c.promo_id
JOIN   sh.times t ON  s.time_id    = t.time_id
GROUP  BY t.calendar_year
ORDER  BY t.calendar_year;


-- Q17. Revenue by channel and category
SELECT ch.channel_desc,
       p.prod_category,
       ROUND(SUM(s.amount_sold), 0) AS revenue
FROM   sh.sales s
JOIN   sh.channels ch ON s.channel_id = ch.channel_id
JOIN   sh.products p  ON s.prod_id    = p.prod_id
GROUP  BY ch.channel_desc, p.prod_category
ORDER  BY ch.channel_desc, revenue DESC;
