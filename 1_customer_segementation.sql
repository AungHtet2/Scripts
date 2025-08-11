WITH customer_total_ltv AS 
(
	SELECT 
			ca.customerkey,
			CONCAT(givenname, ' ', surname) AS full_name,
			sum(ca.total_net_revenue ) AS total_ltv
	FROM chort_analysis ca 
	GROUP BY 
			ca.customerkey , 
			full_name 
), customer_percentile AS 
(
	SELECT 
			PERCENTILE_CONT(0.25) WITHIN GROUP (ORDER BY total_ltv) AS ltv_25_percentile,
			PERCENTILE_CONT(0.75) WITHIN GROUP (ORDER BY total_ltv) AS ltv_75_percentile
	FROM customer_total_ltv 
	
), customer_segements AS 
(
	SELECT 
			c.*,
			CASE 
				WHEN c.total_ltv <  cp.ltv_25_percentile THEN '3 - Low'
				WHEN c.total_ltv <= cp.ltv_75_percentile THEN '2 - Mid'
				ELSE '1 - High'
			END AS customer_segements 
			
	FROM customer_total_ltv AS c,
			customer_percentile AS cp
)

SELECT 	customer_segements,
		sum(total_ltv) AS total_ltv,
		count(customerkey) AS customer_count,
		sum(total_ltv) / count(customerkey) AS avg_ltv
FROM customer_segements
GROUP BY customer_segements
ORDER BY 1 asc;
