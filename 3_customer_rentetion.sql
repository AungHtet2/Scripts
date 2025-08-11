
WITH customer_orderdate AS 
(
	SELECT 
		customerkey,
		orderdate,
		ca.cohort_year ,
		first_purchase_date,
		CONCAT(givenname, ' ', surname) AS full_name,
		row_number() over(PARTITION BY customerkey ORDER BY ca.orderdate desc) AS row_num
	FROM chort_analysis ca 
), customer_churned AS 
(
	SELECT 
		customerkey,
		full_name,
		cohort_year,
		orderdate AS last_purchase_date,
		CASE 
			WHEN orderdate < (SELECT max(orderdate) FROM chort_analysis)::date - INTERVAL '6 months' THEN 'Churned'
			ELSE 'Active'
		END AS customer_status
		
	FROM customer_orderdate 
	WHERE row_num = 1 
			AND first_purchase_date < (SELECT max(orderdate) FROM chort_analysis)::date - INTERVAL '6 months'
),



churned_customer_count AS 
(
	SELECT 
	    cohort_year,
		customer_status,
		count(customerkey ) AS customer_count
	FROM customer_churned 
	GROUP BY cohort_year,customer_status 
)


SELECT 
		*,
		sum(customer_count) OVER(PARTITION BY cohort_year) AS total_customer,
		round(customer_count / sum(customer_count) OVER(PARTITION BY cohort_year),2) AS status_percentage
FROM churned_customer_count ; 

