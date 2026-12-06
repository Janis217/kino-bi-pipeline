SELECT
    saal_id AS auditorium_id,
    {{ to_int('kapazitaet') }} AS capacity,
    {{ cast_error('kapazitaet', to_int('kapazitaet')) }} AS cast_errors,
    _PARTITIONDATE AS delivery_version
FROM {{ source('raw', 'saele') }}
WHERE _PARTITIONDATE = {{ latest_version() }}
