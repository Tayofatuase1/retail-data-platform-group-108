SELECT
    MD5(CAST(p.product_id AS TEXT)) AS product_sk,
    p.product_id,
    p.sku,
    p.product_name,
    COALESCE(c.category_name, 'Uncategorized') AS category_name,
    p.unit_price AS current_unit_price,
    p.cost_price,
    p.is_active
FROM {{ ref('stg_products') }} p
LEFT JOIN {{ ref('stg_categories') }} c
    ON p.category_id = c.category_id