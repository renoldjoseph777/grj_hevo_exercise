with customers as (

    select
        id as customer_id,
        first_name,
        last_name
    from {{ source('hevo_raw', 'RAW_CUSTOMERS') }}

),

orders as (

    select
        id as order_id,
        user_id as customer_id,
        order_date
    from {{ source('hevo_raw', 'RAW_ORDERS') }}

),

payments as (

    select
        order_id,
        amount
    from {{ source('hevo_raw', 'RAW_PAYMENTS') }}

),

customer_orders as (

    select
        c.customer_id,
        c.first_name,
        c.last_name,
        min(o.order_date) as first_order,
        max(o.order_date) as most_recent_order,
        count(distinct o.order_id) as number_of_orders
    from customers c
    left join orders o
        on c.customer_id = o.customer_id
    group by 1,2,3

),

customer_ltv as (

    select
        o.customer_id,
        coalesce(sum(p.amount), 0) as customer_lifetime_value
    from orders o
    left join payments p
        on o.order_id = p.order_id
    group by 1

)

select
    co.customer_id,
    co.first_name,
    co.last_name,
    co.first_order,
    co.most_recent_order,
    co.number_of_orders,
    coalesce(cl.customer_lifetime_value, 0) as customer_lifetime_value
from customer_orders co
left join customer_ltv cl
    on co.customer_id = cl.customer_id