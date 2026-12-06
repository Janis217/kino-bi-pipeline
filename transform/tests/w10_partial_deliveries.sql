{{ config(severity='warn') }}
-- W10 (PR-16): Teillieferungen (geliefert < bestellt).
-- Warnung wie in Woche 11: misst einen bekannten Befund, stoppt nichts (F-02 offen).
SELECT order_line_key FROM {{ ref('fact_order_delivery') }} WHERE is_partial_delivery
