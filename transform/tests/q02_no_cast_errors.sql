-- Q02 Typumwandlung verlustfrei: kein gefüllter Rohwert wird beim Umwandeln stillschweigend leer (E-06).
-- Eine Zeile pro staging-Modell mit Umwandlungsfehlern. Prüft die Schranke int_quality_gate.
SELECT modell, cast_errors FROM {{ ref('int_quality_gate') }} WHERE cast_errors > 0
