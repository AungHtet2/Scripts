SELECT 
	ca.cohort_year,
	count(DISTINCT ca.customerkey ) AS customer_count,
	sum(ca.total_net_revenue ) AS cohort_year_total_net_revenue,
	sum(ca.total_net_revenue ) / count(DISTINCT ca.customerkey ) AS customer_revenue
FROM chort_analysis ca 
GROUP BY ca.cohort_year 
ORDER BY ca.cohort_year asc;