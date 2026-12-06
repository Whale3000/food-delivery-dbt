-- Check whether allocated tips match original order tips
-- Prevent double counting of tips across order lines
WITH original_tips AS (

    SELECT
        order_id,
        MAX(tip) AS original_tip
    FROM {{ ref('stg_orders') }}
    GROUP BY order_id
),
allocated_tips AS (
    SELECT
        order_id,
        SUM(allocated_tip) AS total_allocated_tip
    FROM {{ ref('fct_order_sales') }}
    GROUP BY order_id
)
SELECT
    o.order_id,
    o.original_tip,
    a.total_allocated_tip
FROM original_tips AS o
LEFT JOIN allocated_tips AS a
    ON o.order_id = a.order_id
WHERE
    a.order_id IS NULL
    OR (o.original_tip IS NULL
        AND a.total_allocated_tip IS NOT NULL)
    OR (o.original_tip IS NOT NULL
        AND a.total_allocated_tip IS NULL)
    OR ABS(o.original_tip - a.total_allocated_tip) > 0.000001
