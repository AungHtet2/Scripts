# Intermediate SQL - Sale Analysis

## Overview


## Business Questions
1. Customer Segmentation: Who are our most valuable customers?
2. Cohort Analysis: How do different customer groups generate revenue?
3. Customer Retention: Which customers haven't purchased recently?



## Analysis Approach
### 1. Customer Segmentation: Who are our most valuable customers?
The query calculates total LTV per customer, determines the 25th and 75th percentile thresholds, assigns customers into three LTV-based segments:

1. High: Above the 75th percentile

2.  Mid: Between the 25th and 75th percentiles

3.  Low: Below the 25th percentile
```sql
customer_percentile AS 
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

```
Then it aggregates each segment’s total LTV, customer count, and average LTV.

```sql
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

```

**Visualization**
![customer_segmentation](/image/Customer_Segmentation.png)

**Key Finding**

- High LTV customers contribute the largest share (~65%) of total LTV.

- Mid LTV customers contribute about 32%.

- Low LTV customers contribute only ~2% of total LTV.

**Business Insight**

This distribution follows a Pareto-like principle — a relatively small share of customers is generating the majority of revenue. The large gap between Low and High segments indicates strong concentration, suggesting retention and expansion of High customers will have the most significant financial impact.

**Strategic Recommendations**

1. Prioritize High LTV retention — personalized loyalty programs, premium perks, and exclusive offers.

2. Upsell Mid LTV customers — targeted bundles, product recommendations, and promotions to move them into the High segment.

3. Reevaluate Low LTV acquisition — focus on reducing acquisition costs or designing onboarding flows that accelerate engagement and spending.

4. Behavior analysis — identify what differentiates High LTV customers (purchase frequency, product mix, service usage) and replicate these behaviors in other segments.
### 2. Cohort Analysis: How do different customer groups generate revenue?
We used a cohort analysis query to calculate average revenue per customer for each first purchase year.
The calculation:
```sql
SUM(total_net_revenue) / COUNT(DISTINCT customerkey) AS customer_revenue
```
gives us the average revenue contribution per customer in their starting year.
### 

Query:
```sql
SELECT 
    ca.cohort_year,
    COUNT(DISTINCT ca.customerkey) AS customer_count,
    SUM(ca.total_net_revenue) AS cohort_year_total_net_revenue,
    SUM(ca.total_net_revenue) / COUNT(DISTINCT ca.customerkey) AS customer_revenue
FROM chort_analysis ca 
GROUP BY ca.cohort_year 
ORDER BY ca.cohort_year ASC;

```

**Visualization**
![cohort_analysis](/image/Picture1.png)


**Key Finding**
- Peak customer revenue occurred around 2016–2017 (~3.2K per customer)

- Newer cohorts (2023–2024) average closer to 2.0K per customer, ~35% drop from peak

- Trendline slope indicates steady decline year over year

**Business Insight**
This suggests that the quality or spending power of newly acquired customers has decreased over time.
Potential causes could include:

- Shift in target audience

- Less effective marketing channels

- Increased competition reducing willingness to spend

- Economic or market shifts impacting purchasing behavior

## Strategic Recommendations

1. Optimize acquisition channels — Focus on channels that historically delivered higher-spending cohorts.

2. Increase early spend — Offer bundle discounts or tiered rewards for larger initial purchases.

3. Refine targeting — Analyze demographics of high-value cohorts and target similar profiles.

4. Re-engage low-spend customers — Personalized campaigns to boost spend within first year.

5. Test pricing strategies — Evaluate whether price adjustments or premium offerings improve revenue per customer.

### 3. Customer Retention: Which customers haven't purchased recently?


Query:

1. Identify each customer’s first and most recent purchase date.
```sql
SELECT 
		customerkey,
		orderdate,
		ca.cohort_year ,
		first_purchase_date,
		CONCAT(givenname, ' ', surname) AS full_name,
		row_number() over(PARTITION BY customerkey ORDER BY ca.orderdate desc) AS row_num
	FROM chort_analysis ca 
```
2. Classify customers as Active (purchased within last 6 months) or Churned (no purchase in last 6 months).
```sql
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
```

3. Count the number of Active/Churned customers by cohort year.
```sql
SELECT 
	    cohort_year,
		customer_status,
		count(customerkey ) AS customer_count
	FROM customer_churned 
	GROUP BY cohort_year,customer_status 

```

4. Calculate the percentage of customers retained vs. churned for each cohort.
```sql
SELECT 
		*,
		sum(customer_count) OVER(PARTITION BY cohort_year) AS total_customer,
		round(customer_count / sum(customer_count) OVER(PARTITION BY cohort_year),2) AS status_percentage
FROM churned_customer_count ; 

```

**Visualization**
![customer_retention](/image/customer_retention_churn_by_cohort.png)

**Key Finding**
- Across all cohorts from 2015–2023, retention rates remain low (~8–10%).

- Churn dominates, with 90%+ of customers in older cohorts inactive.

- Slightly higher retention (~10%) in more recent cohorts (2022–2023), but still very low overall.


**Business Insight**
- The business is losing most customers within months of acquisition, indicating poor post-purchase engagement or lack of repeat purchase incentives.

- Higher churn in older cohorts could be natural attrition, but the consistently low retention even in recent years points to systemic retention issues.


## Strategic Recommendations
1. Implement Customer Loyalty Programs — Reward repeat purchases to increase retention beyond 6 months.

2. Personalized Re-engagement Campaigns — Use targeted email/SMS offers for inactive customers before the 6-month mark.

3. Onboarding & Post-Purchase Follow-up — Improve first 30-day engagement to encourage repeat orders early.

4. Product/Service Feedback Loops — Collect feedback from churned customers to identify dissatisfaction drivers.

5. Cohort-Specific Strategies — Focus marketing resources on retaining recent cohorts (2022–2023) where retention potential is higher.


