-- depends_on: {{ ref('int_quality_gate') }}
SELECT auditorium_id AS auditorium_key, capacity FROM {{ ref('stg_saele') }}
