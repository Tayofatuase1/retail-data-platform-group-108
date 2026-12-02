WITH source AS (
    SELECT * FROM {{ source('shop_staging', 'orders') }}
),
cleaned AS (
    SELECT
        order_id::BIGINT AS order_id,
        customer_id::BIGINT AS customer_id,
        shipping_address_id::BIGINT AS shipping_address_id,
        order_date::TIMESTAMP AS order_date,
        CASE
            WHEN LOWER(TRIM(status)) = 'complete' THEN 'completed'
            ELSE LOWER(TRIM(status))
        END AS order_status,
        COALESCE(total_amount, 0)::NUMERIC(12, 2) AS total_amount,
        created_at::TIMESTAMP AS created_at,
        updated_at::TIMESTAMP AS updated_at
    FROM source
    WHERE order_id IS NOT NULL
)
SELECT * FROM cleaned