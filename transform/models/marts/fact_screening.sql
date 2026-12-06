-- depends_on: {{ ref('int_quality_gate') }}
-- Eine Zeile pro Vorstellung mit verkauften Tickets.
SELECT
    screening_id AS screening_key,
    {{ date_key('screening_date') }} AS date_key,
    film_id AS film_key, auditorium_id AS auditorium_key, start_time_local,
    tickets_sold, online_reservations, capacity_at_screening,
    tickets_sold > capacity_at_screening AS is_over_capacity,
    COUNT(*) OVER (PARTITION BY auditorium_id, screening_date, start_time_local) > 1 AS is_same_start_conflict
FROM {{ ref('stg_vorstellungen') }}
