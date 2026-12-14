-- D01 Dashboard = Sternschema: die Dashboard-Tabellen verlieren und erfinden nichts (E-17, vorgeschlagen).
-- Liefert eine Zeile pro Abweichung. Keine fest eingetragenen Zahlen.
WITH checks AS (
    SELECT 'dash_daily Stück' AS pruefung,
        (SELECT SUM(kiosk_units) FROM {{ ref('dash_daily') }}) AS dashboard,
        (SELECT SUM(units) FROM {{ ref('fact_sales') }}) AS stern
    UNION ALL SELECT 'dash_daily Franken',
        (SELECT SUM(kiosk_revenue_chf) FROM {{ ref('dash_daily') }}),
        (SELECT SUM(amount_chf) FROM {{ ref('fact_sales') }})
    UNION ALL SELECT 'dash_daily Besucher',
        (SELECT SUM(visitors) FROM {{ ref('dash_daily') }}),
        (SELECT SUM(tickets_sold) FROM {{ ref('fact_screening') }})
    UNION ALL SELECT 'dash_film Tickets',
        (SELECT SUM(tickets_sold) FROM {{ ref('dash_film') }}),
        (SELECT SUM(tickets_sold) FROM {{ ref('fact_screening') }})
    UNION ALL SELECT 'dash_film eindeutig',
        (SELECT COUNT(*) FROM {{ ref('dash_film') }}),
        (SELECT COUNT(DISTINCT CONCAT(film_key, CAST(week_start AS STRING))) FROM {{ ref('dash_film') }})
    UNION ALL SELECT 'dash_reach alle Produkte im Modell',
        (SELECT COUNT(*) FROM {{ ref('dash_reach') }}),
        (SELECT COUNTIF(in_replenishment_scope) FROM {{ ref('dim_product') }})
    UNION ALL SELECT 'dash_status eine Zeile',
        (SELECT COUNT(*) FROM {{ ref('dash_status') }}),
        1
)
SELECT pruefung, dashboard, stern FROM checks WHERE dashboard IS DISTINCT FROM stern
