
-- Clean and standardize order transaction data

WITH source_data AS (

    SELECT *
    FROM {{ source('food_delivery_raw', 'orders') }}

),

cleaned AS (

    SELECT
        CAST(order_id AS INT64) AS order_id,
        CAST(order_datetime AS TIMESTAMP) AS order_datetime,
        CAST(customer_id AS INT64) AS customer_id,
        CAST(restaurant_id AS INT64) AS restaurant_id,
        CAST(driver_id AS INT64) AS driver_id,
        CAST(item_id AS INT64) AS item_id,
        CAST(quantity AS INT64) AS quantity,
        CAST(unit_price AS NUMERIC) AS unit_price,
        CAST(line_total AS NUMERIC) AS line_total,
        CAST(discount AS NUMERIC) AS discount,
        CAST(tip AS NUMERIC) AS tip,
        COALESCE(
            NULLIF(LOWER(TRIM(payment_method)), ''),
            'unknown'
        ) AS payment_method,
        COALESCE(
            NULLIF(LOWER(TRIM(order_status)), ''),
            'unknown'
        ) AS order_status

    FROM source_data

)

SELECT *
FROM cleaned
