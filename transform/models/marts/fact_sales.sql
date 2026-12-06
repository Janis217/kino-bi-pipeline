-- depends_on: {{ ref('int_quality_gate') }}
-- Eine Zeile pro Kassenposition. Verkäufe, nicht Nachfrage (Ausverkauf ist nicht sichtbar, F-04).
SELECT
    s.sales_line_key,
    {{ date_key('DATE(s.sold_at_local)') }} AS date_key,
    IF(p.product_id IS NULL, '__UNKNOWN__', s.source_product_id) AS product_key,
    s.source_product_id, s.receipt_id, s.sold_at_local, s.units, s.amount_chf,
    s.units < 0 AS is_cancellation,
    s.occurrence_no > 1 AS is_identical_repeat,
    s.occurrence_no
FROM {{ ref('stg_pos') }} AS s
LEFT JOIN {{ ref('int_product_lookup') }} AS p ON p.product_id = s.source_product_id
