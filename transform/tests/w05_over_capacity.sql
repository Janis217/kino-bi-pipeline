{{ config(severity='warn') }}
-- W05 (PR-07): Vorstellungen mit mehr Tickets als Plätzen.
-- Warnung wie in Woche 11: misst einen bekannten Befund, stoppt nichts (F-02 offen).
SELECT screening_key FROM {{ ref('fact_screening') }} WHERE is_over_capacity
