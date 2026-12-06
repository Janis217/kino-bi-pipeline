{{ config(severity='warn') }}
-- W11 (PR-13): Buchbestand ohne Historie, nur ein Änderungszeitpunkt für alle Produkte.
-- Warnung wie in Woche 11: misst einen bekannten Befund, stoppt nichts (F-02 offen).
SELECT 'ein Zeitpunkt' AS befund FROM {{ ref('fact_inventory_snapshot') }} HAVING COUNT(DISTINCT last_changed_at_local) <= 1
