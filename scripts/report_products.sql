/*
===============================================================================
Product Report
===============================================================================
Purpose:
    - This report consolidates key product metrics and behaviors.

Highlights:
    1. Gathers essential fields such as product name, category, subcategory, and cost.
    2. Segments products by revenue to identify High-Performers, Mid-Range, or Low-Performers.
    3. Aggregates product-level metrics:
       - total orders
       - total sales
       - total quantity sold
       - total customers (unique)
       - lifespan (in months)
    4. Calculates valuable KPIs:
       - recency (months since last sale)
       - average order revenue (AOR)
       - average monthly revenue
===============================================================================
*/
-- =============================================================================
-- Create Report: gold.report_products
-- =============================================================================
IF OBJECT_ID('gold.report_products','V') IS NOT NULL
 DROP VIEW gold.report_products;
 GO
CREATE VIEW gold.report_products AS
WITH basic_query AS(
--------------------------------------------------------------------------------
--1)Base Query:Reteives core columns from tables.
--------------------------------------------------------------------------------
SELECT 
f.order_number,
f.order_date,
f.customer_key,
f.sales_amount,
f.quantity,
p.product_key,
p.product_name,
p.category,
p.subcategory,
p.product_cost
FROM gold.fact_sales f
LEFT JOIN gold.dim_products p
ON p.product_key = f.product_key
WHERE f.order_number IS NOT NULL)


,product_aggregation AS(
/*---------------------------------------------------------------------------
2) Customer Aggregations: Summarizes key metrics at the customer level
---------------------------------------------------------------------------*/
SELECT 
product_name,
category,
subcategory,
product_cost,
COUNT(DISTINCT order_number)AS total_order,
COUNT(DISTINCT customer_key)AS total_customers,
SUM(sales_amount)AS total_sales,
COUNT(quantity)AS total_quantity,
MAX(order_date)AS last_order_date,
DATEDIFF(month,MIN(order_date),MAX(order_date)) AS lifespan,
ROUND(AVG(CAST(sales_amount AS FLOAT) / NULLIF(quantity,0)),1) AS avg_selling
FROM basic_query
GROUP BY product_name,
        category,
        subcategory,
        product_cost
        )

/*---------------------------------------------------------------------------
  3) Final Query: Combines all product results into one output
---------------------------------------------------------------------------*/

SELECT 
product_name,
category,
subcategory,
product_cost,
total_order,
total_customers,
total_sales,
total_quantity,
last_order_date,
lifespan,

-- recency (months since last sale)
DATEDIFF(month,last_order_date,GETDATE())AS recency_in_months,

CASE WHEN total_sales > 50000 THEN 'High Performance'
     WHEN total_sales > 10000 THEN 'Mid Performance'
     ELSE 'Low performance'
END revenue_performcnces,

avg_selling,
-- average order revenue (AOR)
CASE WHEN total_order = 0 THEN 0
     ELSE total_sales /total_order
END AS avg_order_revenue,
-- average monthly revenue
CASE WHEN lifespan = 0 THEN total_sales
     ELSE total_sales/lifespan
END AS avg_monthly_revenue

FROM product_aggregation
