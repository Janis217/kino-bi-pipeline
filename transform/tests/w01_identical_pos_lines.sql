{{ config(severity='warn') }}
-- W01 (PR-02): Kassenpositionen mit identischer Vorgängerzeile. Doppelt übertragen oder 2 gleiche Artikel? (F-01)
-- Warnung wie in Woche 11: misst einen bekannten Befund, stoppt nichts (F-02 offen).
SELECT sales_line_key FROM {{ ref('fact_sales') }} WHERE is_identical_repeat
