{{ config(materialized='view') }}
-- Lieferzeiten pro Lieferant, nur aus vollständigen Lieferungen mit positiver Lieferzeit.
SELECT s.supplier_key, s.supplier_name, COUNT(*) AS order_lines,
  COUNTIF(f.delivery_status = 'INCOMPLETE_RECORD') AS incomplete_records,
  COUNTIF(f.is_partial_delivery) AS partial_deliveries,
  COUNTIF(f.is_nonpositive_lead_time) AS nonpositive_lead_time_records,
  COUNTIF(f.lead_time_days > 0 AND f.delivery_status = 'RECORDED') AS valid_lead_time_observations,
  MIN(IF(f.lead_time_days > 0 AND f.delivery_status = 'RECORDED', f.lead_time_days, NULL)) AS min_lead_time_days,
  AVG(IF(f.lead_time_days > 0 AND f.delivery_status = 'RECORDED', f.lead_time_days, NULL)) AS mean_lead_time_days,
  MAX(IF(f.lead_time_days > 0 AND f.delivery_status = 'RECORDED', f.lead_time_days, NULL)) AS max_lead_time_days,
  TRUE AS is_synthetic
FROM {{ ref('fact_order_delivery') }} f
JOIN {{ ref('dim_supplier') }} s USING (supplier_key)
GROUP BY s.supplier_key, s.supplier_name
