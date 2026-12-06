{{ config(severity='warn') }}
-- W09 (PR-15): Lieferungen am Bestelltag oder früher (vermutlich Erfassungsfehler).
-- Warnung wie in Woche 11: misst einen bekannten Befund, stoppt nichts (F-02 offen).
SELECT order_line_key FROM {{ ref('fact_order_delivery') }} WHERE is_nonpositive_lead_time
