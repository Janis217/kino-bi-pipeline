-- Dashboard: eine Zeile mit Datenstand und Belastbarkeit, für die Kopfzeile und die Hinweisbox.
-- Zählt die bekannten Befunde so, wie die Warnungen W01, W03, W04, W07, W08 sie messen. Simulierte Daten.
SELECT
    (SELECT MAX(delivery_version) FROM {{ ref('stg_pos') }}) AS delivery_version,
    (SELECT MAX(DATE(sold_at_local)) FROM {{ ref('fact_sales') }}) AS last_sales_date,
    CURRENT_TIMESTAMP() AS built_at,
    (SELECT COUNTIF(is_identical_repeat) FROM {{ ref('fact_sales') }}) AS identical_pos_lines,
    (SELECT COUNTIF(product_key = '__UNKNOWN__') FROM {{ ref('fact_sales') }}) AS unknown_product_lines,
    (SELECT COUNTIF(is_missing_pos_data AND screenings > 0) FROM {{ ref('dash_daily') }}) AS days_without_pos_data,
    (SELECT COUNTIF(variance_units != 0) FROM {{ ref('fact_inventory_count') }}) AS counts_with_variance,
    (SELECT COUNTIF(count_status = 'COUNTED') FROM {{ ref('fact_inventory_count') }}) AS counts_total,
    (SELECT COUNTIF(delivery_status = 'INCOMPLETE_RECORD') FROM {{ ref('fact_order_delivery') }}) AS incomplete_deliveries,
    FALSE AS stockouts_recorded,
    TRUE AS is_synthetic
