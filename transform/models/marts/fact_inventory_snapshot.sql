-- depends_on: {{ ref('int_quality_gate') }}
-- Aktueller Buchbestand. Die Quelle überschreibt ihn, es gibt keine Historie (PR-13).
SELECT
    CONCAT(b.product_id, ':', FORMAT_DATETIME('%Y-%m-%d %H:%M:%S', b.last_changed_at_local)) AS snapshot_key,
    {{ date_key('DATE(b.last_changed_at_local)') }} AS date_key,
    IF(p.product_id IS NULL, '__UNKNOWN__', b.product_id) AS product_key,
    b.last_changed_at_local, b.book_units
FROM {{ ref('stg_bestand') }} AS b
LEFT JOIN {{ ref('int_product_lookup') }} AS p USING (product_id)
