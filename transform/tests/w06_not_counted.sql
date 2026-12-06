{{ config(severity='warn') }}
-- W06 (PR-10): Inventurzeilen ohne Zählung.
-- Warnung wie in Woche 11: misst einen bekannten Befund, stoppt nichts (F-02 offen).
SELECT inventory_count_key FROM {{ ref('fact_inventory_count') }} WHERE count_status = 'NOT_COUNTED'
