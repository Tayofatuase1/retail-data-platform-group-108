WITH default_addresses AS (
    SELECT
        customer_id,
        city,
        state,
        ROW_NUMBER() OVER (
            PARTITION BY customer_id
            ORDER BY is_default DESC, address_id ASC
        ) AS rn
    FROM {{ ref('stg_addresses') }}
)
SELECT
    MD5(CAST(c.customer_id AS TEXT)) AS customer_sk,
    c.customer_id,
    INITCAP(TRIM(c.first_name)) || ' ' || INITCAP(TRIM(c.last_name)) AS full_name,
    c.email,
    c.phone,
    COALESCE(da.city, 'Unknown') AS city,
    COALESCE(da.state, 'Unknown') AS state,
    COALESCE(r.region, 'Other') AS geopolitical_zone,
    c.signup_date,
    c.is_active
FROM {{ ref('stg_customers') }} c
LEFT JOIN default_addresses da
    ON c.customer_id = da.customer_id AND da.rn = 1
LEFT JOIN {{ ref('state_region_mapping') }} r
    ON INITCAP(TRIM(da.state)) = r.state