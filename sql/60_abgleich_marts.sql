-- Kino BI · Woche 12 · 60_abgleich_marts: dbt (marts) = Prozedur aus Woche 11 (kino_star)?
-- Liest nur. Gültig, solange in raw die vollständige Lieferung 2 (20261102) die neueste ist,
-- denn kino_star ist aus kino_raw gebaut und Lieferung 2 entspricht kino_raw. Simulierte Daten.
-- Multimengen-Vergleich wie Nachweis 1 in 30_nachweise.sql: jede Zeile als JSON, in beide Richtungen gezählt.
-- Erwartet: 0 abweichende Zeilen in allen 14 Objekten. Nicht verglichen: Bauzeitpunkt des Würfels.

SET @@location = 'europe-west6';

CREATE TEMP FUNCTION diff(a ARRAY<STRING>, b ARRAY<STRING>) AS ((
  SELECT COUNT(*) FROM (
    SELECT j, SUM(s) c FROM (SELECT j, 1 s FROM UNNEST(a) j UNION ALL SELECT j, -1 FROM UNNEST(b) j)
    GROUP BY j HAVING c != 0)));

SELECT 'dim_date' AS objekt, (SELECT COUNT(*) FROM `daeng-gcp-leuenja2.marts.dim_date`) AS zeilen_marts, diff(ARRAY(SELECT TO_JSON_STRING(x) FROM `daeng-gcp-leuenja2.kino_star.dim_date` x), ARRAY(SELECT TO_JSON_STRING(x) FROM `daeng-gcp-leuenja2.marts.dim_date` x)) AS abweichende_zeilen
UNION ALL SELECT 'dim_product' AS objekt, (SELECT COUNT(*) FROM `daeng-gcp-leuenja2.marts.dim_product`) AS zeilen_marts, diff(ARRAY(SELECT TO_JSON_STRING(x) FROM `daeng-gcp-leuenja2.kino_star.dim_product` x), ARRAY(SELECT TO_JSON_STRING(x) FROM `daeng-gcp-leuenja2.marts.dim_product` x)) AS abweichende_zeilen
UNION ALL SELECT 'dim_auditorium' AS objekt, (SELECT COUNT(*) FROM `daeng-gcp-leuenja2.marts.dim_auditorium`) AS zeilen_marts, diff(ARRAY(SELECT TO_JSON_STRING(x) FROM `daeng-gcp-leuenja2.kino_star.dim_auditorium` x), ARRAY(SELECT TO_JSON_STRING(x) FROM `daeng-gcp-leuenja2.marts.dim_auditorium` x)) AS abweichende_zeilen
UNION ALL SELECT 'dim_film' AS objekt, (SELECT COUNT(*) FROM `daeng-gcp-leuenja2.marts.dim_film`) AS zeilen_marts, diff(ARRAY(SELECT TO_JSON_STRING(x) FROM `daeng-gcp-leuenja2.kino_star.dim_film` x), ARRAY(SELECT TO_JSON_STRING(x) FROM `daeng-gcp-leuenja2.marts.dim_film` x)) AS abweichende_zeilen
UNION ALL SELECT 'dim_supplier' AS objekt, (SELECT COUNT(*) FROM `daeng-gcp-leuenja2.marts.dim_supplier`) AS zeilen_marts, diff(ARRAY(SELECT TO_JSON_STRING(x) FROM `daeng-gcp-leuenja2.kino_star.dim_supplier` x), ARRAY(SELECT TO_JSON_STRING(x) FROM `daeng-gcp-leuenja2.marts.dim_supplier` x)) AS abweichende_zeilen
UNION ALL SELECT 'fact_sales' AS objekt, (SELECT COUNT(*) FROM `daeng-gcp-leuenja2.marts.fact_sales`) AS zeilen_marts, diff(ARRAY(SELECT TO_JSON_STRING(x) FROM `daeng-gcp-leuenja2.kino_star.fact_sales` x), ARRAY(SELECT TO_JSON_STRING(x) FROM `daeng-gcp-leuenja2.marts.fact_sales` x)) AS abweichende_zeilen
UNION ALL SELECT 'fact_screening' AS objekt, (SELECT COUNT(*) FROM `daeng-gcp-leuenja2.marts.fact_screening`) AS zeilen_marts, diff(ARRAY(SELECT TO_JSON_STRING(x) FROM `daeng-gcp-leuenja2.kino_star.fact_screening` x), ARRAY(SELECT TO_JSON_STRING(x) FROM `daeng-gcp-leuenja2.marts.fact_screening` x)) AS abweichende_zeilen
UNION ALL SELECT 'fact_inventory_count' AS objekt, (SELECT COUNT(*) FROM `daeng-gcp-leuenja2.marts.fact_inventory_count`) AS zeilen_marts, diff(ARRAY(SELECT TO_JSON_STRING(x) FROM `daeng-gcp-leuenja2.kino_star.fact_inventory_count` x), ARRAY(SELECT TO_JSON_STRING(x) FROM `daeng-gcp-leuenja2.marts.fact_inventory_count` x)) AS abweichende_zeilen
UNION ALL SELECT 'fact_inventory_snapshot' AS objekt, (SELECT COUNT(*) FROM `daeng-gcp-leuenja2.marts.fact_inventory_snapshot`) AS zeilen_marts, diff(ARRAY(SELECT TO_JSON_STRING(x) FROM `daeng-gcp-leuenja2.kino_star.fact_inventory_snapshot` x), ARRAY(SELECT TO_JSON_STRING(x) FROM `daeng-gcp-leuenja2.marts.fact_inventory_snapshot` x)) AS abweichende_zeilen
UNION ALL SELECT 'fact_order_delivery' AS objekt, (SELECT COUNT(*) FROM `daeng-gcp-leuenja2.marts.fact_order_delivery`) AS zeilen_marts, diff(ARRAY(SELECT TO_JSON_STRING(x) FROM `daeng-gcp-leuenja2.kino_star.fact_order_delivery` x), ARRAY(SELECT TO_JSON_STRING(x) FROM `daeng-gcp-leuenja2.marts.fact_order_delivery` x)) AS abweichende_zeilen
UNION ALL SELECT 'cube_sales_monthly', (SELECT COUNT(*) FROM `daeng-gcp-leuenja2.marts.cube_sales_monthly`), diff(ARRAY(SELECT TO_JSON_STRING((SELECT AS STRUCT x.* EXCEPT (built_at))) FROM `daeng-gcp-leuenja2.kino_star.cube_sales_monthly` x), ARRAY(SELECT TO_JSON_STRING((SELECT AS STRUCT x.* EXCEPT (built_at))) FROM `daeng-gcp-leuenja2.marts.cube_sales_monthly` x))
UNION ALL SELECT 'v_daily_product_sales' AS objekt, (SELECT COUNT(*) FROM `daeng-gcp-leuenja2.marts.v_daily_product_sales`) AS zeilen_marts, diff(ARRAY(SELECT TO_JSON_STRING(x) FROM `daeng-gcp-leuenja2.kino_star.v_daily_product_sales` x), ARRAY(SELECT TO_JSON_STRING(x) FROM `daeng-gcp-leuenja2.marts.v_daily_product_sales` x)) AS abweichende_zeilen
UNION ALL SELECT 'v_supplier_lead_time' AS objekt, (SELECT COUNT(*) FROM `daeng-gcp-leuenja2.marts.v_supplier_lead_time`) AS zeilen_marts, diff(ARRAY(SELECT TO_JSON_STRING(x) FROM `daeng-gcp-leuenja2.kino_star.v_supplier_lead_time` x), ARRAY(SELECT TO_JSON_STRING(x) FROM `daeng-gcp-leuenja2.marts.v_supplier_lead_time` x)) AS abweichende_zeilen
UNION ALL SELECT 'v_replenishment_readiness' AS objekt, (SELECT COUNT(*) FROM `daeng-gcp-leuenja2.marts.v_replenishment_readiness`) AS zeilen_marts, diff(ARRAY(SELECT TO_JSON_STRING(x) FROM `daeng-gcp-leuenja2.kino_star.v_replenishment_readiness` x), ARRAY(SELECT TO_JSON_STRING(x) FROM `daeng-gcp-leuenja2.marts.v_replenishment_readiness` x)) AS abweichende_zeilen;
