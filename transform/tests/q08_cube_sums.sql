-- Q08 Würfel: jede Aggregationsstufe summiert auf dieselben Zeilen, Stück und Franken wie fact_sales.
-- Liefert jede abweichende Stufe.
SELECT aggregation_level
FROM {{ ref('cube_sales_monthly') }}
GROUP BY aggregation_level
HAVING SUM(source_lines) != (SELECT COUNT(*) FROM {{ ref('fact_sales') }})
    OR SUM(net_units) != (SELECT SUM(units) FROM {{ ref('fact_sales') }})
    OR SUM(net_revenue_chf) != (SELECT SUM(amount_chf) FROM {{ ref('fact_sales') }})
