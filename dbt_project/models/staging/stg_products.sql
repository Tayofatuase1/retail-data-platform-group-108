WITH source AS (
    SELECT * FROM {{ source('shop_staging', 'products') }}
),
cleaned AS (
    SELECT
        product_id::BIGINT AS product_id,
        category_id::INT AS category_id,
        UPPER(TRIM(sku)) AS sku,
        TRIM(product_name) AS product_name,
        COALESCE(unit_price, 0)::NUMERIC(12, 2) AS unit_price,
        COALESCE(cost_price, 0)::NUMERIC(12, 2) AS cost_price,
        COALESCE(is_active, TRUE) AS is_active,
        created_at::TIMESTAMP AS created_at,
        updated_at::TIMESTAMP AS updated_at
    FROM source
    WHERE product_id IS NOT NULL
)
SELECT * FROM cleaned