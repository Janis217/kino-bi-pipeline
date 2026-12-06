SELECT
    SAFE.PARSE_DATE('%Y-%m-%d', datum) AS count_date,
    produkt_id AS product_id,
    {{ to_int('bestand_verbucht') }} AS book_units,
    -- Leer heisst laut Data Dictionary "nicht gezählt", nicht 0. Bleibt NULL.
    {{ to_int('bestand_gezaehlt') }} AS counted_units,
    gezaehlt_von AS counted_by,
    {{ cast_error('datum', "SAFE.PARSE_DATE('%Y-%m-%d', datum)") }}
    + {{ cast_error('bestand_verbucht', to_int('bestand_verbucht')) }}
    + {{ cast_error('bestand_gezaehlt', to_int('bestand_gezaehlt')) }} AS cast_errors,
    _PARTITIONDATE AS delivery_version
FROM {{ source('raw', 'lager_inventur_woechentlich') }}
WHERE _PARTITIONDATE = {{ latest_version() }}
