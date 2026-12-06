-- Welche Artikelnummern im Stamm stehen. Artikel ohne Stammdaten werden in den Fakten zu
-- __UNKNOWN__ (Profiling PR-04), statt still wegzufallen.
SELECT DISTINCT product_id FROM {{ ref('stg_produkte') }}
