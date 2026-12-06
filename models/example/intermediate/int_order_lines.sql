-- Prepare order lines and allocate order-level tips
WITH orders AS (
    SELECT *
    FROM {{ ref('stg_orders') }}
),
order_totals AS (
    SELECT
        order_id,
        SUM(line_total) AS order_total,
        MAX(tip) AS order_tip,
        COUNT(*) AS line_count
    FROM orders
    GROUP BY order_id
),
transformed AS (
    SELECT
        o.order_id,
        o.order_datetime,
        CAST(o.order_datetime AS DATE) AS order_date,
        o.customer_id,
        o.restaurant_id,
        o.driver_id,
        o.item_id,
        o.quantity,
        o.unit_price,
        o.line_total,
        o.discount AS allocated_discount,
        CASE
            WHEN t.order_total > 0
                THEN t.order_tip *
                     SAFE_DIVIDE(o.line_total, t.order_total)
            ELSE SAFE_DIVIDE(t.order_tip, t.line_count)
        END AS allocated_tip,
        o.payment_method,
        o.order_status
    FROM orders AS o
    LEFT JOIN order_totals AS t
        ON o.order_id = t.order_id
)
SELECT *
FROM transformed
