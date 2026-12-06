-- depends_on: {{ ref('int_quality_gate') }}
-- Eine Zeile pro Bestellung mit Wareneingang. Fehlendes Lieferdatum = nicht übertragen.
SELECT
    TO_HEX(SHA256(CONCAT('bestellungen_lieferungen|', o.order_id))) AS order_line_key,
    o.order_id,
    IF(p.product_id IS NULL, '__UNKNOWN__', o.product_id) AS product_key,
    TO_HEX(SHA256(o.supplier_name)) AS supplier_key,
    {{ date_key('o.order_date') }} AS order_date_key,
    {{ date_key('o.delivery_date') }} AS delivery_date_key,
    o.ordered_units, o.delivered_units,
    DATE_DIFF(o.delivery_date, o.order_date, DAY) AS lead_time_days,
    IF(o.delivery_date IS NULL OR o.delivered_units IS NULL, 'INCOMPLETE_RECORD', 'RECORDED') AS delivery_status,
    o.delivered_units < o.ordered_units AS is_partial_delivery,
    DATE_DIFF(o.delivery_date, o.order_date, DAY) <= 0 AS is_nonpositive_lead_time
FROM {{ ref('stg_bestellungen') }} AS o
LEFT JOIN {{ ref('int_product_lookup') }} AS p USING (product_id)
