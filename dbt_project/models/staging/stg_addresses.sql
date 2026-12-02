WITH source AS (
    SELECT * FROM {{ source('shop_staging', 'addresses') }}
),
cleaned AS (
    SELECT
        address_id::BIGINT AS address_id,
        customer_id::BIGINT AS customer_id,
        LOWER(TRIM(address_type)) AS address_type,
        NULLIF(TRIM(address_line), '') AS address_line,
        INITCAP(TRIM(city)) AS city,
        INITCAP(TRIM(state)) AS state,
        COALESCE(NULLIF(TRIM(country), ''), 'Nigeria') AS country,
        NULLIF(TRIM(postal_code), '') AS postal_code,
        COALESCE(is_default, FALSE) AS is_default,
        created_at::TIMESTAMP AS created_at,
        updated_at::TIMESTAMP AS updated_at
    FROM source
    WHERE address_id IS NOT NULL
)
SELECT * FROM cleaned