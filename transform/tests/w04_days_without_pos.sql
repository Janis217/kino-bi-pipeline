{{ config(severity='warn') }}
-- W04 (PR-05): Spieltage mit Vorstellungen, aber ohne Kassendaten.
-- Warnung wie in Woche 11: misst einen bekannten Befund, stoppt nichts (F-02 offen).
SELECT DISTINCT s.date_key FROM {{ ref('fact_screening') }} s
LEFT JOIN (SELECT DISTINCT date_key FROM {{ ref('fact_sales') }}) f USING (date_key)
WHERE f.date_key IS NULL
