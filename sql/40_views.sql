-- Kino BI · 40_views: drei Auswertungs-Views auf kino_star.
-- Stammen ursprünglich aus deploy.py (Woche 9) und lagen bis zum Projektumzug (06.12.2026) nicht im Repo.
-- Nach 20_run_pipeline und dem ersten CALL run_pipeline(TRUE, FALSE) ausführen, weil sie kino_star brauchen.
-- Simulierte Daten.

SET @@location = 'europe-west6';

-- Verkäufe pro Tag und Produkt, mit Besucherzahl des Tages. Verkäufe sind nicht Nachfrage.
CREATE OR REPLACE VIEW `daeng-gcp-leuenja2.kino_star.v_daily_product_sales` AS
WITH sales AS (
  SELECT date_key, product_key, SUM(units) AS net_units,
    SUM(amount_chf) AS net_revenue_chf, COUNT(*) AS source_lines,
    COUNTIF(is_identical_repeat) AS identical_repeat_lines
  FROM `daeng-gcp-leuenja2.kino_star.fact_sales` GROUP BY date_key, product_key
), attendance AS (
  SELECT date_key, SUM(tickets_sold) AS tickets_sold,
    COUNT(*) AS screenings, COUNTIF(is_over_capacity) AS over_capacity_screenings
  FROM `daeng-gcp-leuenja2.kino_star.fact_screening` GROUP BY date_key
)
SELECT d.calendar_date, p.product_key, p.product_name, p.product_group,
  p.in_replenishment_scope, s.net_units, s.net_revenue_chf, s.source_lines,
  s.identical_repeat_lines, a.tickets_sold, a.screenings,
  a.over_capacity_screenings,
  SAFE_DIVIDE(s.net_units, a.tickets_sold) AS units_per_ticket,
  TRUE AS is_synthetic,
  'FULFILLED_SALES_NOT_TOTAL_DEMAND' AS demand_basis
FROM sales s
JOIN `daeng-gcp-leuenja2.kino_star.dim_date` d USING (date_key)
JOIN `daeng-gcp-leuenja2.kino_star.dim_product` p USING (product_key)
LEFT JOIN attendance a USING (date_key);

-- Lieferzeiten pro Lieferant, nur aus vollständigen Lieferungen mit positiver Lieferzeit.
CREATE OR REPLACE VIEW `daeng-gcp-leuenja2.kino_star.v_supplier_lead_time` AS
SELECT s.supplier_key, s.supplier_name, COUNT(*) AS order_lines,
  COUNTIF(f.delivery_status = 'INCOMPLETE_RECORD') AS incomplete_records,
  COUNTIF(f.is_partial_delivery) AS partial_deliveries,
  COUNTIF(f.is_nonpositive_lead_time) AS nonpositive_lead_time_records,
  COUNTIF(f.lead_time_days > 0 AND f.delivery_status = 'RECORDED') AS valid_lead_time_observations,
  MIN(IF(f.lead_time_days > 0 AND f.delivery_status = 'RECORDED', f.lead_time_days, NULL)) AS min_lead_time_days,
  AVG(IF(f.lead_time_days > 0 AND f.delivery_status = 'RECORDED', f.lead_time_days, NULL)) AS mean_lead_time_days,
  MAX(IF(f.lead_time_days > 0 AND f.delivery_status = 'RECORDED', f.lead_time_days, NULL)) AS max_lead_time_days,
  TRUE AS is_synthetic
FROM `daeng-gcp-leuenja2.kino_star.fact_order_delivery` f
JOIN `daeng-gcp-leuenja2.kino_star.dim_supplier` s USING (supplier_key)
GROUP BY s.supplier_key, s.supplier_name;

-- Bereitschaft für die Reichweite (IR-01): gibt bewusst keine Reichweite aus, solange
-- Nachfrage und Ausverkauf nicht beobachtet sind (Eignungsrisiko).
CREATE OR REPLACE VIEW `daeng-gcp-leuenja2.kino_star.v_replenishment_readiness` AS
WITH opening_days AS (
  SELECT DISTINCT date_key FROM `daeng-gcp-leuenja2.kino_star.fact_screening`
), pos_days AS (
  SELECT date_key, COUNT(*) AS lines FROM `daeng-gcp-leuenja2.kino_star.fact_sales` GROUP BY date_key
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
JOIN `daeng-gcp-leuenja2.kino_star.dim_date` d USING (date_key)
CROSS JOIN `daeng-gcp-leuenja2.kino_star.dim_product` p
LEFT JOIN `daeng-gcp-leuenja2.kino_star.fact_inventory_count` c
  ON c.date_key = o.date_key AND c.product_key = p.product_key
LEFT JOIN pos_days s ON s.date_key = o.date_key
WHERE p.in_replenishment_scope;
