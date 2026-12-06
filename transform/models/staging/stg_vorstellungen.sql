SELECT
    vorstellung_id AS screening_id,
    SAFE.PARSE_DATE('%Y-%m-%d', datum) AS screening_date,
    beginn AS start_time_local,
    saal_id AS auditorium_id,
    film_id,
    {{ to_int('tickets_verkauft') }} AS tickets_sold,
    {{ to_int('davon_online_reserviert') }} AS online_reservations,
    -- Kapazität so, wie das Ticketing sie zum Zeitpunkt der Vorstellung meldet (nicht aus der Saalliste).
    {{ to_int('kapazitaet') }} AS capacity_at_screening,
    {{ cast_error('datum', "SAFE.PARSE_DATE('%Y-%m-%d', datum)") }}
    + {{ cast_error('beginn', "SAFE.PARSE_TIME('%H:%M', beginn)") }}
    + {{ cast_error('tickets_verkauft', to_int('tickets_verkauft')) }}
    + {{ cast_error('davon_online_reserviert', to_int('davon_online_reserviert')) }}
    + {{ cast_error('kapazitaet', to_int('kapazitaet')) }} AS cast_errors,
    _PARTITIONDATE AS delivery_version
FROM {{ source('raw', 'ticketing_vorstellungen') }}
WHERE _PARTITIONDATE = {{ latest_version() }}
