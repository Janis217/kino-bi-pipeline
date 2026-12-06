-- Relationaler OLAP-Würfel Monat x Produktgruppe x Produkt (Woche 9).
-- Vor dem Summieren auf aggregation_level filtern.
WITH base AS (
    SELECT
        DATE_TRUNC(d.calendar_date, MONTH) AS sales_month,
        p.product_group, p.product_key, p.in_replenishment_scope, f.units, f.amount_chf
    FROM {{ ref('fact_sales') }} AS f
    JOIN {{ ref('dim_date') }} AS d USING (date_key)
    JOIN {{ ref('dim_product') }} AS p USING (product_key)
)

SELECT
    sales_month, product_group, product_key,
    GROUPING(sales_month) = 1 AS is_all_months,
    GROUPING(product_group) = 1 AS is_all_groups,
    GROUPING(product_key) = 1 AS is_all_products,
    GROUPING(sales_month) * 4 + GROUPING(product_group) * 2 + GROUPING(product_key) AS aggregation_level,
    COUNT(*) AS source_lines,
    SUM(units) AS net_units,
    SUM(amount_chf) AS net_revenue_chf,
    SUM(IF(in_replenishment_scope, units, 0)) AS scope_net_units,
    SUM(IF(in_replenishment_scope, amount_chf, NUMERIC '0')) AS scope_net_revenue_chf,
    TRUE AS is_synthetic,
    CURRENT_TIMESTAMP() AS built_at
FROM base
GROUP BY CUBE (sales_month, product_group, product_key)
