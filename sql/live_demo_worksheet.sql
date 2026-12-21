-- =====================================================================
-- Live demo worksheet: Sales History (SH) analysis
-- Five business questions answered live in Oracle SQL on FreeSQL,
-- including a deliberate mistake (2a) that is debugged and fixed in 2b.
-- Author: Seán Keenan, BAA1117 Data Wrangling & Visual Analytics, DCU
-- =====================================================================


-- 1. How big is the database, and what period does it cover?
SELECT COUNT(*)                     AS sales_rows,
       MIN(time_id)                 AS first_sale,
       MAX(time_id)                 AS last_sale,
       ROUND(SUM(amount_sold), 0)   AS total_revenue,
       COUNT(DISTINCT cust_id)      AS customers,
       COUNT(DISTINCT prod_id)      AS products
FROM   sh.sales;


-- 2a. Is profit keeping up with revenue?  (first attempt: ambiguous promo_id column)
SELECT t.calendar_year,
       ROUND(SUM(s.amount_sold), 0)                                   AS revenue,
       ROUND(SUM(s.amount_sold - s.quantity_sold * c.unit_cost), 0)   AS profit,
       ROUND(100 * SUM(s.amount_sold - s.quantity_sold * c.unit_cost)
                 / SUM(s.amount_sold), 1)                             AS margin_pct
FROM   sh.sales s
JOIN   sh.costs c ON  s.prod_id    = c.prod_id
                  AND s.time_id    = c.time_id
                  AND s.channel_id = c.channel_id
                  AND promo_id     = c.promo_id
JOIN   sh.times t ON  s.time_id    = t.time_id
GROUP  BY t.calendar_year
ORDER  BY t.calendar_year;


-- 2b. Is profit keeping up with revenue?  (fixed)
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


-- 3. Which categories are growing, year on year?  (LAG window function)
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


-- 4. How concentrated is our customer base?  (NTILE window function)
SELECT decile,
       COUNT(*)                                                           AS customers,
       ROUND(SUM(cust_revenue), 0)                                        AS revenue,
       ROUND(100 * SUM(cust_revenue) / SUM(SUM(cust_revenue)) OVER (), 1) AS revenue_share_pct
FROM (
    SELECT cust_id,
           SUM(amount_sold)                                AS cust_revenue,
           NTILE(10) OVER (ORDER BY SUM(amount_sold) DESC) AS decile
    FROM   sh.sales
    GROUP  BY cust_id
)
GROUP  BY decile
ORDER  BY decile;


-- 5. Do promotions make sales bigger and more profitable?
SELECT pr.promo_category,
       COUNT(*)                                                       AS transactions,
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
ORDER  BY avg_sale_value DESC;
