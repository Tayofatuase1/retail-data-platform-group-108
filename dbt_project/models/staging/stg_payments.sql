WITH source AS (
    SELECT * FROM {{ source('shop_staging', 'payments') }}
),
cleaned AS (
    SELECT
        payment_id::BIGINT AS payment_id,
        order_id::BIGINT AS order_id,
        LOWER(TRIM(payment_method)) AS payment_method,
        LOWER(TRIM(payment_status)) AS payment_status,
        COALESCE(amount, 0)::NUMERIC(12, 2) AS amount,
        NULLIF(TRIM(transaction_ref), '') AS transaction_ref,
        paid_at::TIMESTAMP AS paid_at,
        created_at::TIMESTAMP AS created_at,
        updated_at::TIMESTAMP AS updated_at
    FROM source
    WHERE payment_id IS NOT NULL
)
SELECT * FROM cleaned