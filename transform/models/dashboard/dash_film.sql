-- Dashboard, Seite 2: Auslastung pro Film und Kalenderwoche (DC-03, IR-06).
-- Auslastung = verkaufte Tickets / Plätze laut Ticketing. Im Dashboard: SUM(tickets_sold) / SUM(seats).
-- Simulierte Daten (Woche 8).
SELECT
    f.film_key,
    fm.title,
    fm.release_date,
    fm.is_blockbuster,
    DATE_TRUNC(d.calendar_date, ISOWEEK) AS week_start,
    d.iso_week,
    COUNT(*) AS screenings,
    SUM(f.tickets_sold) AS tickets_sold,
    SUM(f.capacity_at_screening) AS seats,
    SAFE_DIVIDE(SUM(f.tickets_sold), SUM(f.capacity_at_screening)) AS occupancy,
    COUNTIF(f.is_over_capacity) AS over_capacity_screenings,
    TRUE AS is_synthetic
FROM {{ ref('fact_screening') }} AS f
JOIN {{ ref('dim_date') }} AS d USING (date_key)
JOIN {{ ref('dim_film') }} AS fm USING (film_key)
GROUP BY f.film_key, fm.title, fm.release_date, fm.is_blockbuster, week_start, d.iso_week
