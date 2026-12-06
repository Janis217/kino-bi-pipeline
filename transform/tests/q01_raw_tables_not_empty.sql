-- Q01 Rohdaten vorhanden: jede der 8 Quelltabellen hat in der neuesten Lieferung mindestens eine Zeile.
-- Ein leerer Export darf nie ein volles Sternschema ersetzen. Jede gelieferte Zeile ist eine leere Tabelle.
-- Prüft die Schranke int_quality_gate: scheitert der Test, baut dbt marts nicht.
SELECT modell FROM {{ ref('int_quality_gate') }} WHERE zeilen = 0
