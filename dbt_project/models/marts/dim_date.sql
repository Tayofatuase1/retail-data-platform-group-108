WITH order_dates AS (
    SELECT DISTINCT CAST(order_date AS DATE) AS full_date
    FROM {{ ref('stg_orders') }}
    WHERE order_date IS NOT NULL
)
SELECT
    CAST(TO_CHAR(full_date, 'YYYYMMDD') AS INT) AS date_sk,
    full_date,
    EXTRACT(YEAR FROM full_date)::INT AS year,
    EXTRACT(MONTH FROM full_date)::INT AS month,
    TRIM(TO_CHAR(full_date, 'Month')) AS month_name,
    EXTRACT(QUARTER FROM full_date)::INT AS quarter,
    EXTRACT(ISODOW FROM full_date)::INT AS day_of_week
FROM order_dates