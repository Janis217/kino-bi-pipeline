-- Q06 Fehlend bleibt fehlend: leere Felder werden nicht zu 0 (Data Dictionary, PR-10, PR-14).
SELECT 'Q06-counts' AS regel
FROM (SELECT COUNTIF(counted_units IS NULL) AS n FROM {{ ref('fact_inventory_count') }}) s,
     (SELECT COUNTIF(bestand_gezaehlt IS NULL) AS n FROM {{ source('raw', 'lager_inventur_woechentlich') }} WHERE _PARTITIONDATE = {{ latest_version() }}) r
WHERE s.n != r.n
UNION ALL
SELECT 'Q06-delivery'
FROM (SELECT COUNTIF(delivery_date_key IS NULL) AS n FROM {{ ref('fact_order_delivery') }}) s,
     (SELECT COUNTIF(lieferdatum IS NULL) AS n FROM {{ source('raw', 'bestellungen_lieferungen') }} WHERE _PARTITIONDATE = {{ latest_version() }}) r
WHERE s.n != r.n
