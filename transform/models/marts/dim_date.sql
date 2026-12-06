-- depends_on: {{ ref('int_quality_gate') }}
-- Kalender von frühestem bis spätestem Datum aller Quellen, ohne Lücken.
SELECT
    {{ date_key('d') }} AS date_key,
    d AS calendar_date,
    EXTRACT(YEAR FROM d) AS year,
    EXTRACT(MONTH FROM d) AS month,
    EXTRACT(ISOWEEK FROM d) AS iso_week,
    MOD(EXTRACT(DAYOFWEEK FROM d) + 5, 7) + 1 AS weekday_iso,   -- Montag = 1 ... Sonntag = 7
    EXTRACT(DAYOFWEEK FROM d) IN (1, 7) AS is_weekend
FROM UNNEST(GENERATE_DATE_ARRAY(
    (SELECT MIN(d) FROM {{ ref('int_all_dates') }}),
    (SELECT MAX(d) FROM {{ ref('int_all_dates') }})
)) AS d
