-- depends_on: {{ ref('int_quality_gate') }}
SELECT
    product_id AS product_key, product_name, product_group, shelf_life_days,
    purchase_price_chf, selling_price_chf,
    -- Projektentscheid: Popcorn (frisch, verdirbt am selben Tag) ist nicht im Nachbestell-Modell.
    product_group != 'Popcorn' AS in_replenishment_scope,
    FALSE AS is_unknown
FROM {{ ref('stg_produkte') }}
UNION ALL
SELECT '__UNKNOWN__', 'Unknown product', 'Unknown', NULL, NULL, NULL, FALSE, TRUE
