# E-commerce sales analysis using MySQL

I was checking the top selling products when I came across **Little Birdie**. It came second with £168,469.60 in sales. When I included cancellations, I got £0.

[My SQL queries](02_analysis.sql) · [PDF report](Ecommerce_Sales_Report.pdf) · [All results](outputs/)

## What happened to that order?

I went back to 9 December 2011. Invoice 581483 had 80,995 units of Little Birdie. Later that day, C581484 had the same quantity with a minus sign. The customer, price and stock code also matched.

I used a self join to check the other large cancellations. I found a similar entry for a storage jar. The file doesn't link credits to their original invoices, so these are likely matches.

| Stock code | Gross sales | Cancellations | Net sales | Rank before → after |
|---|---:|---:|---:|---:|
| 22423 | £174,484.74 | £9,722.55 | £164,762.19 | 1 → 1 |
| 23843 · Little Birdie | £168,469.60 | £168,469.60 | £0.00 | 2 → 3,612 |
| 23166 · Storage jar | £81,700.92 | £77,479.64 | £4,221.28 | 6 → 582 |

I’d check the [credits](outputs/matches.csv) before placing a stock order based on gross sales. For the [product rankings](outputs/products.csv), I used codes starting with a digit to exclude entries like POST and AMAZONFEE. I’d need a product master to verify that rule.

## Did customers spend more in November?

![Monthly order count and average order value from December 2010 through November 2011](monthly_sales.png)

November 2011 had the highest net sales of the 12 full months. I compared it with October to see what changed.

| What I checked | October | November |
|---|---:|---:|
| Orders | 2,040 | 2,769 |
| Average order value | £566.17 | £545.14 |
| Net sales | £1,070,704.67 | £1,461,756.25 |

Net sales rose **36.52%**. The shop had 729 more orders even though the average order fell by £21.03. Cancellations also fell by £36,534.55. I left December 2011 out of the [monthly comparison](outputs/monthly.csv) because the data ends on the 9th.

## How many customers came back?

I counted two invoices on the same day as one shopping day. Of the 4,338 buyers with an ID, 2,790 bought on more than one day. They accounted for **92.09% of gross sales among identified buyers**.

Then I gave everyone the same amount of time. I took each buyer’s first purchase date in the file and used LEAD to find the next one. I stopped at 8 November so everyone had 30 full days to come back. [772 of 4,067 buyers](outputs/repeat_30_days.csv) did, or **18.98%**. I’d use that as a baseline for a reminder test. I can’t see purchases before December 2010, so some buyers may already have been customers.

## How I checked the numbers

- I started with 541,909 invoice lines. I excluded 2,517 with nonpositive prices. The 1,336 quantity and invoice sign mismatches were already in that group. I kept repeated lines because there’s no unique line ID.
- I counted 19,960 distinct positive sales invoices. Average order value is gross sales divided by that count for each month.
- I multiplied quantity by unit price and rounded after summing. Gross sales of £10,666,684.54 less £896,812.49 in credits gave me **£9,769,872.05 in net sales**. This includes fees and postage. A credit can be an adjustment, so I wouldn't call 8.41% a product return rate.
- I kept the 135,080 lines without customer IDs in sales totals. Removing them would leave out £1,469,806.24. I used only positive purchases with IDs for both repeat purchase checks, even if a cancellation followed.

## How I ran it

I used MySQL 8.4. The analysis uses CTEs and window functions, so use MySQL 8 or later. Python only converts the workbook to a tab-separated file. All eight queries are in [02_analysis.sql](02_analysis.sql).

From the project folder, with Python 3 and the MySQL client installed, I ran

```bash
python -m pip install openpyxl==3.1.5
python prepare.py
mysql --local-infile=1 -u root -p < 01_import.sql
mysql -u root -p < 02_analysis.sql
mysql -u root -p < 03_checks.sql
```

Use your own MySQL username. Run these commands in a terminal or Windows Command Prompt. Use a trusted local server with local file loading enabled. [01_import.sql](01_import.sql) replaces the rows in `ecommerce_uci.retail` and rebuilds the sales view. In MySQL Workbench, after importing, open the analysis file and run each question separately.

[prepare.py](prepare.py) downloads the workbook from UCI. If you already have it, save it as `data/Online Retail.xlsx`. I kept all eight columns, converted the dates to MySQL format and replaced tabs and line breaks inside cells with spaces. I left the raw data out of GitHub.

## Where the data came from

Chen, D. (2015). [Online Retail](https://doi.org/10.24432/C5BW33). UCI Machine Learning Repository. [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). I calculated the summaries in this project from the original invoice lines.
