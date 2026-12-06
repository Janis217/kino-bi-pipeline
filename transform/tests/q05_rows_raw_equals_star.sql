-- Q05 Abgleich Zeilen: die Transformation verliert und erfindet keine Zeilen.
-- Rohdaten der neuesten Lieferung gegen die fünf Faktentabellen. Jede gelieferte Zeile ist eine Abweichung.
WITH roh AS (
    SELECT 'fact_sales' AS tabelle, COUNT(*) AS zeilen FROM {{ source('raw', 'kiosk_pos_positionen') }} WHERE _PARTITIONDATE = {{ latest_version() }}
    UNION ALL SELECT 'fact_screening', COUNT(*) FROM {{ source('raw', 'ticketing_vorstellungen') }} WHERE _PARTITIONDATE = {{ latest_version() }}
    UNION ALL SELECT 'fact_inventory_count', COUNT(*) FROM {{ source('raw', 'lager_inventur_woechentlich') }} WHERE _PARTITIONDATE = {{ latest_version() }}
    UNION ALL SELECT 'fact_inventory_snapshot', COUNT(*) FROM {{ source('raw', 'lager_bestand_aktuell') }} WHERE _PARTITIONDATE = {{ latest_version() }}
    UNION ALL SELECT 'fact_order_delivery', COUNT(*) FROM {{ source('raw', 'bestellungen_lieferungen') }} WHERE _PARTITIONDATE = {{ latest_version() }}
),
stern AS (
    SELECT 'fact_sales' AS tabelle, COUNT(*) AS zeilen FROM {{ ref('fact_sales') }}
    UNION ALL SELECT 'fact_screening', COUNT(*) FROM {{ ref('fact_screening') }}
    UNION ALL SELECT 'fact_inventory_count', COUNT(*) FROM {{ ref('fact_inventory_count') }}
    UNION ALL SELECT 'fact_inventory_snapshot', COUNT(*) FROM {{ ref('fact_inventory_snapshot') }}
    UNION ALL SELECT 'fact_order_delivery', COUNT(*) FROM {{ ref('fact_order_delivery') }}
)
SELECT tabelle, roh.zeilen AS roh, stern.zeilen AS stern
FROM roh JOIN stern USING (tabelle)
WHERE roh.zeilen != stern.zeilen
