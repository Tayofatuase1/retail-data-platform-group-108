WITH source AS (
    SELECT * FROM {{ source('shop_staging', 'customers') }}
),
cleaned AS (
    SELECT
        customer_id::BIGINT AS customer_id,
        INITCAP(TRIM(first_name)) AS first_name,
        INITCAP(TRIM(last_name)) AS last_name,
        COALESCE(
            NULLIF(LOWER(TRIM(email)), ''),
            'unknown_' || customer_id::TEXT || '@placeholder.local'
        ) AS email,
        NULLIF(TRIM(phone), '') AS phone,
        signup_date::DATE AS signup_date,
        COALESCE(is_active, TRUE) AS is_active,
        created_at::TIMESTAMP AS created_at,
        updated_at::TIMESTAMP AS updated_at
    FROM source
    WHERE customer_id IS NOT NULL
)
SELECT * FROM cleaned