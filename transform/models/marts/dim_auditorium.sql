SELECT auditorium_id AS auditorium_key, capacity FROM {{ ref('stg_saele') }}
