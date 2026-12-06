{{ config(severity='warn') }}
-- W08 (PR-14): Bestellungen ohne Lieferdatum oder Liefermenge.
-- Warnung wie in Woche 11: misst einen bekannten Befund, stoppt nichts (F-02 offen).
SELECT order_line_key FROM {{ ref('fact_order_delivery') }} WHERE delivery_status = 'INCOMPLETE_RECORD'
