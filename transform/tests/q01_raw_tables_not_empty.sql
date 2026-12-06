-- Q01 Rohdaten vorhanden: jede der 8 Quelltabellen hat in der neuesten Lieferung mindestens eine Zeile.
-- Ein leerer Export darf nie ein volles Sternschema ersetzen. Jede gelieferte Zeile ist eine leere Tabelle.
-- Hängt an allen staging-Modellen: scheitert er, baut dbt intermediate und marts nicht (Schranke).
SELECT tabelle FROM (
    SELECT 'stg_produkte' AS tabelle, COUNT(*) AS zeilen FROM {{ ref('stg_produkte') }}
    UNION ALL SELECT 'stg_saele', COUNT(*) FROM {{ ref('stg_saele') }}
    UNION ALL SELECT 'stg_filme', COUNT(*) FROM {{ ref('stg_filme') }}
    UNION ALL SELECT 'stg_vorstellungen', COUNT(*) FROM {{ ref('stg_vorstellungen') }}
    UNION ALL SELECT 'stg_pos', COUNT(*) FROM {{ ref('stg_pos') }}
    UNION ALL SELECT 'stg_bestand', COUNT(*) FROM {{ ref('stg_bestand') }}
    UNION ALL SELECT 'stg_inventur', COUNT(*) FROM {{ ref('stg_inventur') }}
    UNION ALL SELECT 'stg_bestellungen', COUNT(*) FROM {{ ref('stg_bestellungen') }}
)
WHERE zeilen = 0
