-- Q08 Würfel: genau 8 Aggregationsstufen und genau ein Gesamttotal.
SELECT 'Q08-levels' AS regel
FROM {{ ref('cube_sales_monthly') }}
HAVING COUNT(DISTINCT aggregation_level) != 8 OR COUNTIF(aggregation_level = 7) != 1
