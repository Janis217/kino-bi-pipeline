-- Q08 Würfel: jede Zelle einmal pro Stufe, ALL-Kennzeichen konsistent.
SELECT 'doppelte Zelle' AS befund
FROM {{ ref('cube_sales_monthly') }}
GROUP BY sales_month, product_group, product_key, aggregation_level
HAVING COUNT(*) > 1
UNION ALL
SELECT 'Kennzeichen inkonsistent'
FROM {{ ref('cube_sales_monthly') }}
WHERE is_all_months != (sales_month IS NULL) OR is_all_groups != (product_group IS NULL)
    OR is_all_products != (product_key IS NULL)
    OR aggregation_level != IF(is_all_months, 4, 0) + IF(is_all_groups, 2, 0) + IF(is_all_products, 1, 0)
