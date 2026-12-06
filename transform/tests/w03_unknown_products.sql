{{ config(severity='warn') }}
-- W03 (PR-04): Kassenpositionen mit Artikel ohne Stammdaten (als __UNKNOWN__ geführt).
-- Warnung wie in Woche 11: misst einen bekannten Befund, stoppt nichts (F-02 offen).
SELECT sales_line_key FROM {{ ref('fact_sales') }} WHERE product_key = '__UNKNOWN__'
