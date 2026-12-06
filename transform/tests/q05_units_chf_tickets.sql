-- Q05 Abgleich Mengen: Summe Stück und Franken der Kasse sowie Summe Tickets roh = Stern.
-- Liefert eine Zeile pro Grösse mit Abweichung.
WITH pos AS (
    SELECT SUM(CAST(menge AS NUMERIC)) AS stueck, SUM(CAST(betrag_chf AS NUMERIC)) AS chf
    FROM {{ source('raw', 'kiosk_pos_positionen') }} WHERE _PARTITIONDATE = {{ latest_version() }}
),
tickets AS (
    SELECT SUM(CAST(tickets_verkauft AS INT64)) AS tickets
    FROM {{ source('raw', 'ticketing_vorstellungen') }} WHERE _PARTITIONDATE = {{ latest_version() }}
),
stern AS (
    SELECT
        (SELECT SUM(units) FROM {{ ref('fact_sales') }}) AS stueck,
        (SELECT SUM(amount_chf) FROM {{ ref('fact_sales') }}) AS chf,
        (SELECT SUM(tickets_sold) FROM {{ ref('fact_screening') }}) AS tickets
)
SELECT 'Q05-units' AS regel FROM pos, stern WHERE pos.stueck != stern.stueck
UNION ALL SELECT 'Q05-chf' FROM pos, stern WHERE pos.chf != stern.chf
UNION ALL SELECT 'Q05-tickets' FROM tickets, stern WHERE tickets.tickets != stern.tickets
