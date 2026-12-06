-- Q02 Typumwandlung verlustfrei: kein gefüllter Rohwert wird beim Umwandeln stillschweigend leer (E-06).
-- Liefert eine Zeile pro staging-Modell mit Umwandlungsfehlern. Hängt an allen staging-Modellen (Schranke).
SELECT modell, fehler FROM (
    SELECT 'stg_produkte' AS modell, SUM(cast_errors) AS fehler FROM {{ ref('stg_produkte') }}
    UNION ALL SELECT 'stg_saele', SUM(cast_errors) FROM {{ ref('stg_saele') }}
    UNION ALL SELECT 'stg_filme', SUM(cast_errors) FROM {{ ref('stg_filme') }}
    UNION ALL SELECT 'stg_vorstellungen', SUM(cast_errors) FROM {{ ref('stg_vorstellungen') }}
    UNION ALL SELECT 'stg_pos', SUM(cast_errors) FROM {{ ref('stg_pos') }}
    UNION ALL SELECT 'stg_bestand', SUM(cast_errors) FROM {{ ref('stg_bestand') }}
    UNION ALL SELECT 'stg_inventur', SUM(cast_errors) FROM {{ ref('stg_inventur') }}
    UNION ALL SELECT 'stg_bestellungen', SUM(cast_errors) FROM {{ ref('stg_bestellungen') }}
)
WHERE fehler > 0
