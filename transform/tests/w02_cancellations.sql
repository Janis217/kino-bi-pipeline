{{ config(severity='warn') }}
-- W02 (PR-03): Stornopositionen (Menge negativ).
-- Warnung wie in Woche 11: misst einen bekannten Befund, stoppt nichts (F-02 offen).
SELECT sales_line_key FROM {{ ref('fact_sales') }} WHERE is_cancellation
