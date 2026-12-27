-- I run this once from the project folder after converting the Excel file.
create database if not exists ecommerce_uci;
use ecommerce_uci;

create table if not exists retail (
    invoice_no varchar(20),
    stock_code varchar(30),
    description varchar(255),
    quantity int,
    invoice_date datetime,
    unit_price decimal(14,4),
    customer_id int,
    country varchar(80)
) character set utf8mb4;

-- This table is only for this project. Reloading replaces its rows.
start transaction;
delete from retail;
load data local infile 'data/sales.tsv'
into table retail character set utf8mb4
fields terminated by '\t' escaped by ''
lines terminated by '\n'
ignore 1 lines
(invoice_no,stock_code,description,quantity,invoice_date,unit_price,@id,country)
set customer_id = nullif(@id,'');
show warnings limit 10;
commit;

-- One invoice can have several products. I keep the individual lines here.
create or replace sql security invoker view sales as
select *, quantity * unit_price as amount,
       case when invoice_no like 'C%' then 'Cancellation' else 'Sale' end as entry_type
from retail
where unit_price > 0
and ((invoice_no like 'C%' and quantity < 0)
  or (invoice_no not like 'C%' and quantity > 0));
