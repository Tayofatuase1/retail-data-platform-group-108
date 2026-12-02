WITH source AS (
    SELECT * FROM {{ source('shop_staging', 'categories') }}
),
cleaned AS (
    SELECT
        category_id::INT AS category_id,
        INITCAP(TRIM(category_name)) AS category_name,
        NULLIF(TRIM(description), '') AS description,
        created_at::TIMESTAMP AS created_at,
        updated_at::TIMESTAMP AS updated_at
    FROM source
    WHERE category_id IS NOT NULL
)
SELECT * FROM cleaned