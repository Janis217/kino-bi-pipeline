-- Die Schranke in dbt: ein Knoten zwischen staging und marts. Eine Zeile pro staging-Modell mit
-- Zeilenzahl und Umwandlungsfehlern. Die Pflichtregeln Q01, Q02 und die Testregel Q99 prüfen nur
-- dieses Modell. Scheitert eine, überspringt dbt build alles, was davon abhängt, also alle marts;
-- marts behält dann den letzten guten Stand. Jede Tabelle in marts hängt darum an diesem Modell.
SELECT 'stg_produkte' AS modell, COUNT(*) AS zeilen, COALESCE(SUM(cast_errors), 0) AS cast_errors FROM {{ ref('stg_produkte') }}
UNION ALL SELECT 'stg_saele', COUNT(*), COALESCE(SUM(cast_errors), 0) FROM {{ ref('stg_saele') }}
UNION ALL SELECT 'stg_filme', COUNT(*), COALESCE(SUM(cast_errors), 0) FROM {{ ref('stg_filme') }}
UNION ALL SELECT 'stg_vorstellungen', COUNT(*), COALESCE(SUM(cast_errors), 0) FROM {{ ref('stg_vorstellungen') }}
UNION ALL SELECT 'stg_pos', COUNT(*), COALESCE(SUM(cast_errors), 0) FROM {{ ref('stg_pos') }}
UNION ALL SELECT 'stg_bestand', COUNT(*), COALESCE(SUM(cast_errors), 0) FROM {{ ref('stg_bestand') }}
UNION ALL SELECT 'stg_inventur', COUNT(*), COALESCE(SUM(cast_errors), 0) FROM {{ ref('stg_inventur') }}
UNION ALL SELECT 'stg_bestellungen', COUNT(*), COALESCE(SUM(cast_errors), 0) FROM {{ ref('stg_bestellungen') }}
