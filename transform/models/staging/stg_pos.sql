WITH numbered AS (
    SELECT
        r.*,
        _PARTITIONDATE AS delivery_version,
        -- Die Kasse liefert keine Positionsnummer (PR-02). Vollständig identische Zeilen sind nicht
        -- unterscheidbar; wir nummerieren sie innerhalb der Gruppe (Entscheid E-02, F-01 offen).
        ROW_NUMBER() OVER (
            PARTITION BY beleg_id, zeitstempel, produkt_id, menge, betrag_chf ORDER BY beleg_id
        ) AS occurrence_no
    FROM {{ source('raw', 'kiosk_pos_positionen') }} AS r
    WHERE _PARTITIONDATE = {{ latest_version() }}
)

SELECT
    -- Schlüssel aus dem Inhalt plus Nummer in der Gruppe: unabhängig von der Reihenfolge der Datei.
    TO_HEX(SHA256(TO_JSON_STRING(STRUCT(beleg_id, zeitstempel, produkt_id, menge, betrag_chf, occurrence_no)))) AS sales_line_key,
    beleg_id AS receipt_id,
    SAFE.PARSE_DATETIME('%Y-%m-%d %H:%M:%S', zeitstempel) AS sold_at_local,
    produkt_id AS source_product_id,
    {{ to_int('menge') }} AS units,
    SAFE_CAST(betrag_chf AS NUMERIC) AS amount_chf,
    occurrence_no,
    {{ cast_error('zeitstempel', "SAFE.PARSE_DATETIME('%Y-%m-%d %H:%M:%S', zeitstempel)") }}
    + {{ cast_error('menge', to_int('menge')) }}
    + {{ cast_error('betrag_chf', 'SAFE_CAST(betrag_chf AS NUMERIC)') }} AS cast_errors,
    delivery_version
FROM numbered
