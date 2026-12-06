SELECT
    produkt_id AS product_id,
    name AS product_name,
    produktgruppe AS product_group,
    {{ to_int('haltbarkeit_tage') }} AS shelf_life_days,
    SAFE_CAST(einkaufspreis_chf AS NUMERIC) AS purchase_price_chf,
    SAFE_CAST(verkaufspreis_chf AS NUMERIC) AS selling_price_chf,
    {{ cast_error('haltbarkeit_tage', to_int('haltbarkeit_tage')) }}
    + {{ cast_error('einkaufspreis_chf', 'SAFE_CAST(einkaufspreis_chf AS NUMERIC)') }}
    + {{ cast_error('verkaufspreis_chf', 'SAFE_CAST(verkaufspreis_chf AS NUMERIC)') }} AS cast_errors,
    _PARTITIONDATE AS delivery_version
FROM {{ source('raw', 'produkte') }}
WHERE _PARTITIONDATE = {{ latest_version() }}
