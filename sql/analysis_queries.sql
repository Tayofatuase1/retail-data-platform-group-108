-- ============================================================================
-- Online Retail Data Platform - Business Analysis Queries (Part E)
-- ============================================================================

-- 1. Monthly Revenue and Month-over-Month (MoM) Comparison (CTE + LAG)
-- Interpretation: Tracks monthly net revenue performance and percentage growth/contraction against the immediately preceding month.
WITH monthly_revenue AS (
    SELECT
        d.year,
        d.month,
        d.month_name,
        SUM(f.net_revenue)::NUMERIC(14, 2) AS total_net_revenue,
        COUNT(DISTINCT f.order_id) AS total_orders
    FROM analytics_analytics.fact_order_items f
    JOIN analytics_analytics.dim_date d
        ON f.date_sk = d.date_sk
    GROUP BY d.year, d.month, d.month_name
)
SELECT
    year,
    month,
    month_name,
    total_orders,
    total_net_revenue,
    LAG(total_net_revenue) OVER (ORDER BY year, month) AS prev_month_revenue,
    (total_net_revenue - LAG(total_net_revenue) OVER (ORDER BY year, month))::NUMERIC(14, 2) AS mom_revenue_change,
    ROUND(
        (
            (total_net_revenue - LAG(total_net_revenue) OVER (ORDER BY year, month))
            / NULLIF(LAG(total_net_revenue) OVER (ORDER BY year, month), 0)
        ) * 100.0,
        2
    ) AS mom_growth_pct
FROM monthly_revenue
ORDER BY year, month;


-- 2. Top 5 Products by Revenue Within Each Category (Window Ranking Function)
-- Interpretation: Identifies the highest-earning SKUs inside every product category so merchandising can prioritize top performers.
WITH product_category_revenue AS (
    SELECT
        p.category_name,
        p.product_id,
        p.sku,
        p.product_name,
        SUM(f.net_revenue)::NUMERIC(14, 2) AS total_revenue,
        SUM(f.quantity)::BIGINT AS total_units_sold
    FROM analytics_analytics.fact_order_items f
    JOIN analytics_analytics.dim_product p
        ON f.product_sk = p.product_sk
    GROUP BY p.category_name, p.product_id, p.sku, p.product_name
),
ranked_products AS (
    SELECT
        *,
        DENSE_RANK() OVER (
            PARTITION BY category_name
            ORDER BY total_revenue DESC, product_id ASC
        ) AS revenue_rank
    FROM product_category_revenue
)
SELECT
    category_name,
    revenue_rank,
    product_id,
    sku,
    product_name,
    total_units_sold,
    total_revenue
FROM ranked_products
WHERE revenue_rank <= 5
ORDER BY category_name, revenue_rank, total_revenue DESC;


-- 3. Customer Lifetime Value and Tier Classification (Gold, Silver, Bronze)
-- Interpretation: Segments customers by total net revenue generated using NTILE quartiles into Gold (top tier), Silver (mid tier), and Bronze (lower tiers).
WITH customer_spend AS (
    SELECT
        c.customer_sk,
        c.customer_id,
        c.full_name,
        c.geopolitical_zone,
        COUNT(DISTINCT f.order_id) AS orders_count,
        COUNT(f.order_item_id) AS items_purchased,
        COALESCE(SUM(f.net_revenue), 0)::NUMERIC(14, 2) AS lifetime_value
    FROM analytics_analytics.dim_customer c
    LEFT JOIN analytics_analytics.fact_order_items f
        ON c.customer_sk = f.customer_sk
    GROUP BY c.customer_sk, c.customer_id, c.full_name, c.geopolitical_zone
),
tiered_customers AS (
    SELECT
        *,
        NTILE(4) OVER (ORDER BY lifetime_value DESC, customer_id ASC) AS spend_quartile
    FROM customer_spend
)
SELECT
    customer_id,
    full_name,
    geopolitical_zone,
    orders_count,
    items_purchased,
    lifetime_value,
    CASE
        WHEN spend_quartile = 1 THEN 'Gold'
        WHEN spend_quartile IN (2, 3) THEN 'Silver'
        ELSE 'Bronze'
    END AS customer_tier
FROM tiered_customers
ORDER BY lifetime_value DESC, customer_id ASC;


-- 4. Payment Success Rate by Payment Method
-- Interpretation: Compares checkout reliability across payment methods by measuring the share of successful payment attempts out of all attempts.
SELECT
    payment_method,
    COUNT(*) AS total_attempts,
    COUNT(*) FILTER (WHERE payment_status = 'successful') AS successful_payments,
    COUNT(*) FILTER (WHERE payment_status = 'failed') AS failed_payments,
    COUNT(*) FILTER (WHERE payment_status = 'pending') AS pending_payments,
    COUNT(*) FILTER (WHERE payment_status = 'refunded') AS refunded_payments,
    ROUND(
        (COUNT(*) FILTER (WHERE payment_status = 'successful')::NUMERIC / NULLIF(COUNT(*), 0)) * 100.0,
        2
    ) AS success_rate_pct,
    COALESCE(SUM(amount) FILTER (WHERE payment_status = 'successful'), 0)::NUMERIC(14, 2) AS successful_amount
FROM analytics_staging.stg_payments
GROUP BY payment_method
ORDER BY success_rate_pct DESC, total_attempts DESC;


-- 5. New Versus Returning Customers Each Month
-- Interpretation: Separates first-time buyers (by first order month) from repeat customers in each active month to measure customer retention momentum.
WITH customer_orders_by_month AS (
    SELECT DISTINCT
        d.year,
        d.month,
        d.month_name,
        f.customer_sk,
        MIN(d.full_date) OVER (PARTITION BY f.customer_sk) AS first_order_date
    FROM analytics_analytics.fact_order_items f
    JOIN analytics_analytics.dim_date d
        ON f.date_sk = d.date_sk
),
classified_monthly_customers AS (
    SELECT
        year,
        month,
        month_name,
        customer_sk,
        CASE
            WHEN EXTRACT(YEAR FROM first_order_date) = year
             AND EXTRACT(MONTH FROM first_order_date) = month
            THEN 'new'
            ELSE 'returning'
        END AS customer_type
    FROM customer_orders_by_month
)
SELECT
    year,
    month,
    month_name,
    COUNT(*) FILTER (WHERE customer_type = 'new') AS new_customers,
    COUNT(*) FILTER (WHERE customer_type = 'returning') AS returning_customers,
    COUNT(*) AS total_active_customers,
    ROUND(
        (COUNT(*) FILTER (WHERE customer_type = 'returning')::NUMERIC / NULLIF(COUNT(*), 0)) * 100.0,
        2
    ) AS returning_customer_share_pct
FROM classified_monthly_customers
GROUP BY year, month, month_name
ORDER BY year, month;