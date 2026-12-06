-- Create the customer dimension with SCD Type 2 history
WITH customer_history AS (
    SELECT *
    FROM {{ ref('snap_customers') }}
),
current_attributes AS (
    SELECT *
    FROM {{ ref('stg_customers') }}
),
first_order_date AS (

    SELECT MIN(CAST(order_datetime AS DATE)) AS start_date
    FROM {{ ref('stg_orders') }}
),
dimension AS (
    SELECT
        FARM_FINGERPRINT(h.dbt_scd_id) AS customer_key,
        h.customer_id,
        c.first_name,
        c.last_name,
        c.email,
        h.city,
        h.state,
        h.zip,
        h.loyalty_tier,
        h.signup_date,
        CASE
            WHEN ROW_NUMBER() OVER (
                PARTITION BY h.customer_id
                ORDER BY h.dbt_valid_from
            ) = 1
                THEN LEAST(
                    d.start_date,
                    DATE(h.dbt_valid_from)
                )
            ELSE DATE(h.dbt_valid_from)
        END AS effective_date,
        COALESCE(
            DATE(h.dbt_valid_to),
            DATE '9999-12-31'
        ) AS expiration_date,

        h.dbt_valid_to IS NULL AS is_current

    FROM customer_history AS h
    LEFT JOIN current_attributes AS c
        ON h.customer_id = c.customer_id
    CROSS JOIN first_order_date AS d
)
SELECT *
FROM dimension
