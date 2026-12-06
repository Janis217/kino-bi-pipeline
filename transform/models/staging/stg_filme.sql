SELECT
    film_id,
    titel AS title,
    SAFE.PARSE_DATE('%Y-%m-%d', startdatum) AS release_date,
    -- Blockbuster ist laut Dateninventar eine Einschätzung des Verleihers, kodiert als 1/0.
    CASE blockbuster WHEN '1' THEN TRUE WHEN '0' THEN FALSE END AS is_blockbuster,
    {{ cast_error('startdatum', "SAFE.PARSE_DATE('%Y-%m-%d', startdatum)") }}
    + IF(blockbuster IS NOT NULL AND blockbuster NOT IN ('0', '1'), 1, 0) AS cast_errors,
    _PARTITIONDATE AS delivery_version
FROM {{ source('raw', 'filme_startkalender') }}
WHERE _PARTITIONDATE = {{ latest_version() }}
