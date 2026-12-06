{{ config(materialized='view') }}
-- Verkäufe pro Tag und Produkt, mit Besucherzahl des Tages. Verkäufe sind nicht Nachfrage.
WITH sales AS (
  SELECT date_key, product_key, SUM(units) AS net_units,
    SUM(amount_chf) AS net_revenue_chf, COUNT(*) AS source_lines,
    COUNTIF(is_identical_repeat) AS identical_repeat_lines
  FROM {{ ref('fact_sales') }} GROUP BY date_key, product_key
), attendance AS (
  SELECT date_key, SUM(tickets_sold) AS tickets_sold,
    COUNT(*) AS screenings, COUNTIF(is_over_capacity) AS over_capacity_screenings
  FROM {{ ref('fact_screening') }} GROUP BY date_key
)
SELECT d.calendar_date, p.product_key, p.product_name, p.product_group,
  p.in_replenishment_scope, s.net_units, s.net_revenue_chf, s.source_lines,
  s.identical_repeat_lines, a.tickets_sold, a.screenings,
  a.over_capacity_screenings,
  SAFE_DIVIDE(s.net_units, a.tickets_sold) AS units_per_ticket,
  TRUE AS is_synthetic,
  'FULFILLED_SALES_NOT_TOTAL_DEMAND' AS demand_basis
FROM sales s
JOIN {{ ref('dim_date') }} d USING (date_key)
JOIN {{ ref('dim_product') }} p USING (product_key)
LEFT JOIN attendance a USING (date_key)
