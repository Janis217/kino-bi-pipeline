{{ config(severity='warn') }}
-- W07 (PR-11): Zählungen, die vom verbuchten Bestand abweichen.
-- Warnung wie in Woche 11: misst einen bekannten Befund, stoppt nichts (F-02 offen).
SELECT inventory_count_key FROM {{ ref('fact_inventory_count') }} WHERE variance_units != 0
