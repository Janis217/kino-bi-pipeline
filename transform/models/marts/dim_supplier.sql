-- depends_on: {{ ref('int_quality_gate') }}
-- Lieferanten aus den Bestellungen; Schlüssel = SHA-256 des Namens.
SELECT DISTINCT TO_HEX(SHA256(supplier_name)) AS supplier_key, supplier_name
FROM {{ ref('stg_bestellungen') }}
WHERE supplier_name IS NOT NULL
