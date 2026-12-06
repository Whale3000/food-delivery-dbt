
{% snapshot snap_customers %}

{{
    config(
        target_schema=target.schema,
        unique_key='customer_id',
        strategy='check',
        check_cols=[
            'city',
            'state',
            'zip',
            'loyalty_tier'
        ]
    )
}}

-- Track historical changes in customer attributes

SELECT *
FROM {{ ref('stg_customers') }}

{% endsnapshot %}
