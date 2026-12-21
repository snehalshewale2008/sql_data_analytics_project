--Advance Data Analytics
--STEP:7 Change over time
--Analyse sales performce over time
SELECT
YEAR(order_date)AS order_year,
MONTH(order_date)AS order_month,
SUM(sales_amount)AS total_sales,
COUNT(DISTINCT customer_key)AS total_customers,
SUM(quantity)AS total_quantity
FROM gold.fact_sales
WHERE order_date IS NOT NULL
GROUP BY YEAR(order_date),MONTH(order_date)
ORDER BY YEAR(order_date),MONTH(order_date)

--OR

SELECT
DATETRUNC(month,order_date)AS order_date,
SUM(sales_amount)AS total_sales,
COUNT(DISTINCT customer_key)AS total_customers,
SUM(quantity)AS total_quantity
FROM gold.fact_sales
WHERE order_date IS NOT NULL
GROUP BY DATETRUNC(month,order_date)
ORDER BY DATETRUNC(month,order_date)
--OR

SELECT
FORMAT(order_date,'yyyy-MMM') AS order_date,
SUM(sales_amount)AS total_sales,
COUNT(DISTINCT customer_key)AS total_customers,
SUM(quantity)AS total_quantity
FROM gold.fact_sales
WHERE order_date IS NOT NULL
GROUP BY FORMAT(order_date,'yyyy-MMM')
ORDER BY FORMAT(order_date,'yyyy-MMM')

--STEP8: Cumulative Analysis
--Calculate total sales per month and running total sales over time

SELECT 
order_date,
total_sales,
SUM(total_sales)OVER(PARTITION BY order_date ORDER BY order_date)AS running_total,
AVG(avg_sales)OVER(PARTITION BY order_date ORDER BY order_date)AS moving_avg
FROM
(SELECT
DATETRUNC(month,order_date) AS order_date,
SUM(sales_amount)AS total_sales,
AVG(price) AS avg_sales
FROM gold.fact_sales
WHERE order_date IS NOT NULL
GROUP BY DATETRUNC(month,order_date)
)t

--STEP9: Performance Analysis
--Analyse yearly performance of product by comparing each product sales
--to both it's average sales performance and the previous year sales
WITH yearly_product_sales AS (
SELECT 
YEAR(f.order_date) AS order_year,
p.product_name,
SUM(f.sales_amount) AS cuurent_sales
FROM gold.fact_sales f
LEFT JOIN gold.dim_products p
ON f.product_key = p.product_key
WHERE f.order_date IS NOT NULL
GROUP BY YEAR(f.order_date),
p.product_name
)
SELECT 
order_year,
product_name,
cuurent_sales,
AVG(cuurent_sales)OVER(PARTITION BY product_name) AS average_sales,
cuurent_sales-AVG(cuurent_sales)OVER(PARTITION BY product_name) AS diff_avg,
CASE WHEN cuurent_sales-AVG(cuurent_sales)OVER(PARTITION BY product_name) < 0 THEN 'Below Avg'
	 WHEN cuurent_sales-AVG(cuurent_sales)OVER(PARTITION BY product_name) > 0 THEN 'Above Avg'
	 ELSE 'Avg'
END change_avg,
--Year-To-Year analysis
LAG(cuurent_sales)OVER(PARTITION BY product_name ORDER BY order_year)AS py_sales ,
cuurent_sales - LAG(cuurent_sales)OVER(PARTITION BY product_name ORDER BY order_year) AS diff_py,
CASE WHEN cuurent_sales - LAG(cuurent_sales)OVER(PARTITION BY product_name ORDER BY order_year) > 0 THEN 'Increased Sales'
	 WHEN cuurent_sales - LAG(cuurent_sales)OVER(PARTITION BY product_name ORDER BY order_year) < 0 THEN 'Decreased Sales'
	 ELSE 'No Change'
END py_change
FROM yearly_product_sales
ORDER BY product_name,order_year

--STEP10:PART-WHOLE-ANALYSIS
--which catrgories the most to overall sells.

WITH sales_category AS (
SELECT
p.category,
SUM(f.sales_amount) AS total_sum
FROM gold.fact_sales f
LEFT JOIN gold.dim_products p
ON p.product_key = f.product_key
GROUP BY p.category
)
SELECT 
category,
total_sum,
SUM(total_sum)OVER()AS total_sales,
CONCAT(ROUND((CAST(total_sum AS float) / SUM(total_sum)OVER())*100,2),'%') AS percent_of_total
FROM sales_category
ORDER BY total_sum DESC

--STEP 11:segment analysis
--Segment products into sales range and count how many products fall into each segment.
WITH product_segment AS(
SELECT 
product_key,
product_name,
product_cost,
CASE WHEN product_cost < 100 THEN 'Below 100'
	 WHEN product_cost BETWEEN 100 AND 500 THEN '100-500'
	 WHEN product_cost BETWEEN 500 AND 1000 THEN '500-1000'
	 ELSE 'Above 1000'
END cost_range
FROM gold.dim_products)

SELECT 
cost_range,
COUNT(product_name)AS total_product
FROM product_segment
GROUP BY cost_range
ORDER BY total_product DESC
/*Group customers in three segments based on theire spending behavier:
VIP:Customer with at least 12 months history and spending more than £5,000
Regular :Customer with at least 12 months history and spending  £5,000 or less.
New : customers with lifespan less than 12 months
and find total number of customers each group*/
WITH customer_spending AS(
SELECT 
c.customer_key,
SUM(f.sales_amount) AS total_spending,
MIN(f.order_date) first_order,
MAX(f.order_date) last_order,
DATEDIFF(month,MIN(f.order_date),MAX(f.order_date)) lifespan
FROM gold.fact_sales f
LEFT JOIN gold.dim_customers c
ON f.customer_key = c.customer_key
GROUP BY c.customer_key)

SELECT
customer_segments,
COUNT(customer_key)Number_of_customers
FROM(
SELECT
customer_key,
CASE WHEN lifespan >=12 AND total_spending>5000 THEN 'VIP'
	WHEN lifespan >= 12 AND total_spending<=5000 THEN 'Regular'
	ELSE 'New'	
END Customer_segments	
FROM customer_spending)t
GROUP BY Customer_segments

