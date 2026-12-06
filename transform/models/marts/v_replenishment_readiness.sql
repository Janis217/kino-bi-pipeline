{{ config(materialized='view') }}
-- Bereitschaft für die Reichweite (IR-01): gibt bewusst keine Reichweite aus, solange
-- Nachfrage und Ausverkauf nicht beobachtet sind (Eignungsrisiko).
WITH opening_days AS (
  SELECT DISTINCT date_key FROM {{ ref('fact_screening') }}
), pos_days AS (
  SELECT date_key, COUNT(*) AS lines FROM {{ ref('fact_sales') }} GROUP BY date_key
)
SELECT d.calendar_date, p.product_key, p.product_group,
  c.counted_units, c.book_units, c.variance_units,
  COALESCE(c.count_status, 'NO_COUNT_RECORD') AS count_status,
  IF(s.lines IS NULL, 'NO_POS_EXPORT', 'POS_PRESENT_COVERAGE_UNVERIFIED') AS pos_status,
  'NOT_OBSERVED' AS stockout_observation_status,
  CAST(NULL AS FLOAT64) AS expected_demand_units,
  CAST(NULL AS FLOAT64) AS coverage_days,
  'INSUFFICIENT_DEMAND_AND_AVAILABILITY_EVIDENCE' AS recommendation_status,
  TRUE AS is_synthetic
FROM opening_days o
JOIN {{ ref('dim_date') }} d USING (date_key)
CROSS JOIN {{ ref('dim_product') }} p
LEFT JOIN {{ ref('fact_inventory_count') }} c
  ON c.date_key = o.date_key AND c.product_key = p.product_key
LEFT JOIN pos_days s ON s.date_key = o.date_key
WHERE p.in_replenishment_scope
