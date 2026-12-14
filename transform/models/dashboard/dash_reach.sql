-- Dashboard, Seite 1: Reichweite des Lagers je Produkt (IR-01), mit dem Signal aus der Antwortkarte DC-01:
-- unter 3 Tagen (= angenommene Lieferzeit) braucht es eine Zusatzbestellung.
-- Näherung (Entscheid E-15): Buchbestand geteilt durch den durchschnittlichen Tagesverkauf der letzten 7 Kassentage.
-- Grenzen: Verkauf ist nicht Nachfrage (PR-06), der Buchbestand weicht oft von der Zählung ab (W07),
-- und die Rechnung schaut zurück, nicht voraus auf Spitzentage. Popcorn ist ausserhalb des Modells.
-- Im Dashboard je Produktgruppe: SUM(book_units) / SUM(avg_daily_units). Simulierte Daten (Woche 8).
WITH stichtag AS (
    SELECT MAX(DATE(sold_at_local)) AS reference_date FROM {{ ref('fact_sales') }}
),
last7 AS (
    SELECT f.product_key, SUM(f.units) AS units_last_7_days
    FROM {{ ref('fact_sales') }} AS f
    CROSS JOIN stichtag
    WHERE DATE(f.sold_at_local) BETWEEN DATE_SUB(stichtag.reference_date, INTERVAL 6 DAY) AND stichtag.reference_date
    GROUP BY f.product_key
)

SELECT
    p.product_key,
    p.product_name,
    p.product_group,
    stichtag.reference_date,
    b.book_units,
    b.last_changed_at_local AS book_units_changed_at,
    COALESCE(l.units_last_7_days, 0) AS units_last_7_days,
    COALESCE(l.units_last_7_days, 0) / 7 AS avg_daily_units,
    SAFE_DIVIDE(b.book_units, COALESCE(l.units_last_7_days, 0) / 7) AS coverage_days,
    3 AS signal_threshold_days,
    CASE
        WHEN b.book_units IS NULL THEN 'kein Bestand erfasst'
        WHEN COALESCE(l.units_last_7_days, 0) <= 0 THEN 'kein Verkauf'
        WHEN SAFE_DIVIDE(b.book_units, l.units_last_7_days / 7) < 3 THEN 'unter 3 Tagen: Zusatzmenge prüfen'
        ELSE 'reicht'
    END AS signal_status,
    TRUE AS is_synthetic
FROM {{ ref('dim_product') }} AS p
CROSS JOIN stichtag
LEFT JOIN {{ ref('fact_inventory_snapshot') }} AS b USING (product_key)
LEFT JOIN last7 AS l USING (product_key)
WHERE p.in_replenishment_scope
