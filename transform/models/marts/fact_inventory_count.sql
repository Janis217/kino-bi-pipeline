-- depends_on: {{ ref('int_quality_gate') }}
-- Wöchentliche Inventur: verbucht vs. gezählt. Nicht gezählt bleibt NULL, nicht 0.
SELECT
    CONCAT(CAST(i.count_date AS STRING), ':', i.product_id) AS inventory_count_key,
    {{ date_key('i.count_date') }} AS date_key,
    IF(p.product_id IS NULL, '__UNKNOWN__', i.product_id) AS product_key,
    i.book_units, i.counted_units,
    i.counted_units - i.book_units AS variance_units,
    IF(i.counted_units IS NULL, 'NOT_COUNTED', 'COUNTED') AS count_status
FROM {{ ref('stg_inventur') }} AS i
LEFT JOIN {{ ref('int_product_lookup') }} AS p USING (product_id)
