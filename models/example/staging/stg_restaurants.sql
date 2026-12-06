
-- Clean and standardize restaurant information

WITH source_data AS (

    SELECT *
    FROM {{ source('food_delivery_raw', 'restaurants') }}

),

cleaned AS (

    SELECT
        CAST(restaurant_id AS INT64) AS restaurant_id,
        TRIM(restaurant_name) AS restaurant_name,
        TRIM(cuisine) AS cuisine,
        TRIM(city) AS city,
        UPPER(TRIM(state)) AS state,
        CAST(zip AS STRING) AS zip,
        CAST(commission_rate AS NUMERIC) AS commission_rate,
        CAST(is_active AS BOOL) AS is_active

    FROM source_data

)

SELECT *
FROM cleaned
