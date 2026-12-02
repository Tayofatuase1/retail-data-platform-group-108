{{
    config(
        materialized='incremental',
        unique_key='order_item_id'
    )
}}

SELECT
    MD5(CAST(oi.order_item_id AS TEXT)) AS order_item_sk,
    oi.order_item_id,
    oi.order_id,
    MD5(CAST(o.customer_id AS TEXT)) AS customer_sk,
    MD5(CAST(oi.product_id AS TEXT)) AS product_sk,
    CAST(TO_CHAR(CAST(o.order_date AS DATE), 'YYYYMMDD') AS INT) AS date_sk,
    o.order_status,
    oi.quantity,
    oi.unit_price,
    oi.discount_pct,
    ROUND(
        oi.quantity * oi.unit_price * (1 - COALESCE(oi.discount_pct, 0) / 100.0),
        2
    )::NUMERIC(14, 2) AS net_revenue,
    oi.updated_at
FROM {{ ref('stg_order_items') }} oi
JOIN {{ ref('stg_orders') }} o
    ON oi.order_id = o.order_id

{% if is_incremental() %}
WHERE oi.updated_at > (SELECT COALESCE(MAX(updated_at), '1900-01-01'::TIMESTAMP) FROM {{ this }})
{% endif %}