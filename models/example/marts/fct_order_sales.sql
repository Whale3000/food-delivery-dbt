WITH order_lines AS (
    SELECT *
    FROM {{ ref('int_order_lines') }}
),
customers AS (
    SELECT *
    FROM {{ ref('dim_customer') }}
),
fact AS (
    SELECT
        ROW_NUMBER() OVER (
            ORDER BY
                o.order_id,
                o.item_id,
                o.order_datetime,
                o.quantity,
                o.unit_price,
                o.line_total,
                o.allocated_discount,
                o.allocated_tip
        ) AS order_line_key,
        c.customer_key,
        o.order_id,
        o.restaurant_id,
        o.item_id,
        o.driver_id,
        o.order_date,
        o.payment_method,
        o.order_status,
        o.quantity,
        o.unit_price,
        o.line_total,
        o.allocated_discount,
        o.allocated_tip
    FROM order_lines AS o
    LEFT JOIN customers AS c
        ON o.customer_id = c.customer_id
        AND o.order_date >= c.effective_date
        AND o.order_date < c.expiration_date
)
SELECT *
FROM fact
