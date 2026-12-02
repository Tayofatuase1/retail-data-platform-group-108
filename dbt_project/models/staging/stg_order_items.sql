WITH source AS (
    SELECT * FROM {{ source('shop_staging', 'order_items') }}
),
cleaned AS (
    SELECT
        order_item_id::BIGINT AS order_item_id,
        order_id::BIGINT AS order_id,
        product_id::BIGINT AS product_id,
        quantity::INT AS quantity,
        unit_price::NUMERIC(12, 2) AS unit_price,
        COALESCE(discount_pct, 0)::NUMERIC(5, 2) AS discount_pct,
        created_at::TIMESTAMP AS created_at,
        updated_at::TIMESTAMP AS updated_at
    FROM source
    WHERE order_item_id IS NOT NULL
      AND quantity > 0
      AND unit_price > 0
)
SELECT * FROM cleaned