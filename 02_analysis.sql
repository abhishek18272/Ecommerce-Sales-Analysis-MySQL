use ecommerce_uci;

-- 1. What do I lose if I drop every row with a missing customer ID?
select count(*) as total_lines, min(invoice_date) as first_entry, max(invoice_date) as last_entry,
       sum(customer_id is null) as missing_id, sum(unit_price <= 0) as zero_or_negative_price,
       sum(quantity = 0 or (quantity < 0) <> (invoice_no like 'C%')) as sign_mismatch
from retail;

-- 2. How much did cancellations take off the total?
select count(*) as included_lines,
       count(distinct case when entry_type = 'Sale' then invoice_no end) as orders,
       round(sum(case when amount > 0 then amount else 0 end),2) as gross_gbp,
       round(-sum(case when amount < 0 then amount else 0 end),2) as cancelled_gbp,
       round(sum(amount),2) as net_gbp,
       round(sum(case when customer_id is null then amount else 0 end),2) as unknown_net_gbp
from sales;

-- 3. Did sales go up because of more orders or larger baskets?
-- December 2011 stops on the 9th. I left it out of month-on-month comparisons.
with monthly as (
    select date_format(invoice_date,'%Y-%m') as sales_month,
           count(distinct case when amount > 0 then invoice_no end) as orders,
           sum(case when amount > 0 then amount else 0 end) as gross,
           sum(amount) as net
    from sales
    where invoice_date < '2011-12-01'
    group by sales_month
), previous as (
    select *, lag(net) over(order by sales_month) as last_month
    from monthly
)
select sales_month, orders, round(gross/orders,2) as avg_order_gbp,
       round(gross,2) as gross_gbp, round(gross-net,2) as cancelled_gbp,
       round(net,2) as net_gbp, round(100*(net-last_month)/last_month,2) as growth_pct
from previous
order by sales_month;

-- 4. Which invoices explain the biggest gaps?
select invoice_no, date(invoice_date) as invoice_day, stock_code, description,
       quantity, round(amount,2) as amount_gbp
from sales
where amount < 0
order by amount, invoice_no, stock_code
limit 10;

-- 5. Did the same customer buy the same quantity at the same price that day?
-- A match is a lead. The file has no original invoice reference on a cancellation.
with large_credits as (
    select * from sales where amount <= -10000
)
select c.invoice_no as credit, c.stock_code, date(c.invoice_date) as sale_day,
       round(-c.amount,2) as credit_gbp, count(distinct s.invoice_no) as possible_orders,
       min(s.invoice_no) as first_invoice
from large_credits c
left join sales s on s.customer_id = c.customer_id and s.stock_code = c.stock_code
    and s.quantity = -c.quantity and s.unit_price = c.unit_price
    and date(s.invoice_date) = date(c.invoice_date) and s.invoice_date <= c.invoice_date
group by c.invoice_no, c.stock_code, date(c.invoice_date), c.amount
order by credit_gbp desc;

-- 6. Who came back on a different day? Two invoices on one day count once.
with buyers as (
    select customer_id, count(distinct date(invoice_date)) as days_bought,
           sum(amount) as gross
    from sales
    where amount > 0 and customer_id is not null
    group by customer_id
)
select if(days_bought = 1,'One day','Multiple days') as shopping_days,
       count(*) as customers, round(100*count(*)/sum(count(*)) over(),2) as customer_pct,
       round(sum(gross),2) as gross_gbp,
       round(100*sum(gross)/sum(sum(gross)) over(),2) as gross_pct
from buyers
group by shopping_days
order by customers desc;

-- 7. Give each buyer the same 30 days to come back.
-- I stop on December 8 because the last day ends around lunchtime.
with days as (
    select distinct customer_id, date(invoice_date) as purchase_day
    from sales where amount > 0 and customer_id is not null
), visits as (
    select *, lead(purchase_day) over(partition by customer_id order by purchase_day) as next_day,
           row_number() over(partition by customer_id order by purchase_day) as visit
    from days
)
select date_format(purchase_day,'%Y-%m') as first_seen, count(*) as buyers,
       count(case when datediff(next_day,purchase_day) <= 30 then 1 end) as came_back,
       round(100*count(case when datediff(next_day,purchase_day) <= 30 then 1 end)/count(*),2) as repeat_pct
from visits
where visit = 1 and purchase_day <= '2011-11-08'
group by first_seen
order by first_seen;

-- 8. Would I pick the same products if I ranked them before cancellations?
-- I use stock codes beginning with a digit to leave out labels like POST and MANUAL.
with products as (
    select stock_code, sum(if(amount > 0,amount,0)) as gross, sum(amount) as net
    from sales
    where stock_code regexp '^[0-9]'
    group by stock_code
), ranked as (
    select *, dense_rank() over(order by gross desc) as gross_rank,
           dense_rank() over(order by net desc) as net_rank
    from products
)
select stock_code, round(gross,2) as gross_gbp, round(gross-net,2) as cancelled_gbp,
       round(net,2) as net_gbp, gross_rank, net_rank
from ranked
where gross_rank <= 10 or net_rank <= 10
order by gross_rank,stock_code;
