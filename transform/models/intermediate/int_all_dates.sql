-- Alle Datumsangaben aller Quellen, eine Zeile pro Vorkommen. Grundlage für dim_date.
SELECT release_date AS d FROM {{ ref('stg_filme') }}
UNION ALL SELECT screening_date FROM {{ ref('stg_vorstellungen') }}
UNION ALL SELECT DATE(sold_at_local) FROM {{ ref('stg_pos') }}
UNION ALL SELECT count_date FROM {{ ref('stg_inventur') }}
UNION ALL SELECT order_date FROM {{ ref('stg_bestellungen') }}
UNION ALL SELECT delivery_date FROM {{ ref('stg_bestellungen') }}
UNION ALL SELECT DATE(last_changed_at_local) FROM {{ ref('stg_bestand') }}
