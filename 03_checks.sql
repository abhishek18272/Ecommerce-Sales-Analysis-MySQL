use ecommerce_uci;

-- I compare these with the Excel file and the numbers I got in my first run.
-- All columns should return 1 for the UCI workbook.
select count(*) = 541909 as row_count_ok,
       sum(customer_id is null) = 135080 as missing_ids_ok,
       min(invoice_date) = '2010-12-01 08:26:00' as start_ok,
       max(invoice_date) = '2011-12-09 12:50:00' as end_ok
from retail;

select count(*) = 539392 as included_lines_ok,
       count(distinct if(amount > 0,invoice_no,null)) = 19960 as order_count_ok,
       round(sum(amount),2) = 9769872.05 as net_ok,
       round(sum(if(customer_id is null,amount,0)),2) = 1469806.24 as missing_id_sales_ok,
       count(distinct if(amount > 0,customer_id,null)) = 4338 as buyers_ok
from sales;
