-- Q08 Würfel: genau 8 Aggregationsstufen und genau ein Gesamttotal.
SELECT 'Q08-levels' AS regel
FROM (
    SELECT COUNT(DISTINCT aggregation_level) AS stufen, COUNTIF(aggregation_level = 7) AS totale
    FROM {{ ref('cube_sales_monthly') }}
)
WHERE stufen != 8 OR totale != 1
