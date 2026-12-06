SELECT
    bestell_id AS order_id,
    lieferant AS supplier_name,
    produkt_id AS product_id,
    SAFE.PARSE_DATE('%Y-%m-%d', bestelldatum) AS order_date,
    {{ to_int('bestellmenge') }} AS ordered_units,
    -- Leeres Lieferdatum heisst laut Data Dictionary "nicht übertragen", nicht "nicht geliefert".
    SAFE.PARSE_DATE('%Y-%m-%d', lieferdatum) AS delivery_date,
    {{ to_int('liefermenge') }} AS delivered_units,
    {{ cast_error('bestelldatum', "SAFE.PARSE_DATE('%Y-%m-%d', bestelldatum)") }}
    + {{ cast_error('bestellmenge', to_int('bestellmenge')) }}
    + {{ cast_error('lieferdatum', "SAFE.PARSE_DATE('%Y-%m-%d', lieferdatum)") }}
    + {{ cast_error('liefermenge', to_int('liefermenge')) }} AS cast_errors,
    _PARTITIONDATE AS delivery_version
FROM {{ source('raw', 'bestellungen_lieferungen') }}
WHERE _PARTITIONDATE = {{ latest_version() }}
