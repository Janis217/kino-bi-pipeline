-- Dashboard, Seite 1: ein Tag pro Zeile, vom ersten bis zum letzten Kassentag.
-- Besucher (Tickets) und Kioskverkauf nebeneinander, dazu Wochenende und Filmstarts als Nachfrage-Treiber (IR-02).
-- Verkäufe sind nicht Nachfrage: Ist ein Produkt ausverkauft, sieht die Kasse null Verkäufe (PR-06, IR-04 offen).
-- Simulierte Daten (Woche 8).
WITH bounds AS (
    SELECT MIN(DATE(sold_at_local)) AS first_day, MAX(DATE(sold_at_local)) AS last_day
    FROM {{ ref('fact_sales') }}
),
sales AS (
    SELECT
        f.date_key,
        SUM(f.units) AS kiosk_units,
        SUM(f.amount_chf) AS kiosk_revenue_chf,
        SUM(IF(p.in_replenishment_scope, f.units, 0)) AS scope_units,
        COUNT(*) AS sales_lines
    FROM {{ ref('fact_sales') }} AS f
    JOIN {{ ref('dim_product') }} AS p USING (product_key)
    GROUP BY f.date_key
),
screenings AS (
    SELECT date_key, SUM(tickets_sold) AS visitors, COUNT(*) AS screenings
    FROM {{ ref('fact_screening') }}
    GROUP BY date_key
),
film_starts AS (
    SELECT
        {{ date_key('release_date') }} AS date_key,
        STRING_AGG(title, ', ' ORDER BY title) AS film_starts,
        LOGICAL_OR(is_blockbuster) AS is_blockbuster_start
    FROM {{ ref('dim_film') }}
    GROUP BY 1
)

SELECT
    d.date_key,
    d.calendar_date,
    d.iso_week,
    d.weekday_iso,
    ['Mo', 'Di', 'Mi', 'Do', 'Fr', 'Sa', 'So'][OFFSET(d.weekday_iso - 1)] AS weekday_name,
    d.is_weekend,
    COALESCE(sc.visitors, 0) AS visitors,
    COALESCE(sc.screenings, 0) AS screenings,
    -- NULL statt 0, wenn an einem Tag keine Kassendaten vorliegen (W04): fehlend bleibt fehlend (Q06).
    s.kiosk_units,
    s.kiosk_revenue_chf,
    s.scope_units,
    SAFE_DIVIDE(s.kiosk_units, sc.visitors) AS units_per_visitor,
    s.sales_lines IS NULL AS is_missing_pos_data,
    fs.film_starts,
    COALESCE(fs.is_blockbuster_start, FALSE) AS is_blockbuster_start,
    TRUE AS is_synthetic
FROM {{ ref('dim_date') }} AS d
CROSS JOIN bounds
LEFT JOIN sales AS s USING (date_key)
LEFT JOIN screenings AS sc USING (date_key)
LEFT JOIN film_starts AS fs USING (date_key)
WHERE d.calendar_date BETWEEN bounds.first_day AND bounds.last_day
