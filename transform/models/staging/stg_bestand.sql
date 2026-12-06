SELECT
    produkt_id AS product_id,
    {{ to_int('bestand') }} AS book_units,
    SAFE.PARSE_DATETIME('%Y-%m-%d %H:%M:%S', letzte_aenderung) AS last_changed_at_local,
    {{ cast_error('bestand', to_int('bestand')) }}
    + {{ cast_error('letzte_aenderung', "SAFE.PARSE_DATETIME('%Y-%m-%d %H:%M:%S', letzte_aenderung)") }} AS cast_errors,
    _PARTITIONDATE AS delivery_version
FROM {{ source('raw', 'lager_bestand_aktuell') }}
WHERE _PARTITIONDATE = {{ latest_version() }}
