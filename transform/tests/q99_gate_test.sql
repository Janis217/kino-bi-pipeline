-- Q99 nur im Test der Schranke: eine Pflichtregel, die nicht bestehen kann, wenn die Umgebungsvariable
-- KINO_TEST_FAIL=true gesetzt ist (eine einzelne Execution des Jobs, siehe deploy/lektion2.sh)
-- oder lokal dbt build --vars '{test_fail: true}'. Prüft die Schranke int_quality_gate:
-- scheitert sie, baut dbt marts nicht, und marts behält den letzten guten Stand.
SELECT 'Q99-test' AS regel
FROM {{ ref('int_quality_gate') }}
WHERE {{ 'TRUE' if (var('test_fail') or env_var('KINO_TEST_FAIL', 'false') == 'true') else 'FALSE' }}
LIMIT 1
