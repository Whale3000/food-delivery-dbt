
-- Clean and standardize customer information

WITH source_data AS (

    SELECT *
    FROM {{ source('food_delivery_raw', 'customers') }}

),

cleaned AS (

    SELECT
        CAST(customer_id AS INT64) AS customer_id,
        TRIM(first_name) AS first_name,
        TRIM(last_name) AS last_name,
        LOWER(TRIM(email)) AS email,
        TRIM(city) AS city,
        UPPER(TRIM(state)) AS state,
        CAST(zip AS STRING) AS zip,
        TRIM(loyalty_tier) AS loyalty_tier,
        CAST(signup_date AS DATE) AS signup_date

    FROM source_data

)

SELECT *
FROM cleaned
