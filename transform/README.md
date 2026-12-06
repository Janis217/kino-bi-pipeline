# transform: dbt-Projekt der Kino-Pipeline (Woche 12)

Baut aus der neuesten Lieferung in `raw` das Sternschema und den OLAP-Würfel. Läuft als
Cloud-Run-Job `transform-kino` (Container aus diesem Ordner) und wird vom Workflow
`kino-pipeline` nach dem Qualitätsscan gestartet. Aufbau wie `referenz/transform` im
Data-Engineering-Tutorial (Lektion 2, Exkurs dbt). Die Daten sind simuliert (Woche 8), nicht echt.

## Schichten

| Dataset | Modelle | Was passiert |
|---|---|---|
| `staging` | 8 × `stg_…` | eine Quelltabelle pro Modell, nur die neueste Lieferung (Makro `latest_version`), Typen gesetzt, Umwandlungsfehler gezählt (`cast_errors`, E-06) |
| `intermediate` | `int_all_dates`, `int_product_lookup`, `int_quality_gate` | Bausteine, die mehrere Marts brauchen, und die Schranke |
| `marts` | 5 Dimensionen, 5 Fakten, `cube_sales_monthly`, 3 Views | das Sternschema; gleiche Tabellen und Spalten wie `kino_star` aus Woche 11 |

Die Logik ist eins zu eins aus `sql/10_staging.sql` und `sql/20_run_pipeline.sql` übernommen.
Neu ist nur, dass staging nicht `kino_raw` liest, sondern die neueste Partition von `raw`.

## Die Regeln aus Woche 11 als dbt-Tests

Alle 35 Pflichtregeln und alle 11 Warnungen sind übernommen. Pflicht = `severity: error`
(der Job scheitert), Warnung = `severity: warn` (wird gemeldet, stoppt nichts, F-02 bleibt offen).

| Regel Woche 11 | dbt-Test | Wo |
|---|---|---|
| Q01 Rohdaten vorhanden | `q01_raw_tables_not_empty` | `tests/` |
| Q02 Typumwandlung verlustfrei | `q02_no_cast_errors` | `tests/` |
| Q03 × 10 Schlüssel eindeutig und gefüllt | `q03_<tabelle>_unique` und `q03_<tabelle>_not_null` | `models/marts/schema.yml` |
| Q04 × 13 Beziehungen | `q04_…` (relationships) | `models/marts/schema.yml` |
| Q05 × 4 Abgleich roh = Stern | `q05_rows_raw_equals_star`, `q05_units_chf_tickets` | `tests/` |
| Q06 × 2 fehlend bleibt fehlend | `q06_missing_stays_missing` | `tests/` |
| Q07 Pflichtfelder gefüllt | `q07_…_not_null` (5 Spalten) | `models/marts/schema.yml` |
| Q08 × 3 Würfel | `q08_cube_levels`, `q08_cube_sums`, `q08_cube_cells` | `tests/` |
| Q99 Test der Schranke | `q99_gate_test` | `tests/` |
| W01–W11 | `w01_…` bis `w11_…` | `tests/` |

## Die Schranke

1. **Vor dbt:** Der Dataplex-Scan `pos-quality` prüft die Kassendaten in `raw`
   (`checks/pos_quality.yaml`). Besteht er nicht, startet der Workflow dbt gar nicht.
2. **In dbt, nach staging:** `int_quality_gate` fasst alle staging-Modelle zusammen (Zeilen,
   Umwandlungsfehler), und jede Tabelle in marts hängt daran. Q01, Q02 und Q99 prüfen nur dieses
   Modell. Scheitert einer, überspringt `dbt build` alle marts; `marts` behält den letzten guten Stand.
   (Ein Test, der direkt an mehreren Modellen hängt, blockiert in dbt nur Modelle, die von allen
   abhängen. Darum der eine Knoten dazwischen.)
3. **In dbt, nach marts:** Q03 bis Q08 prüfen die fertigen Tabellen. Scheitert einer, endet der
   Job rot und der Alarm meldet es, aber die betroffene Tabelle ist dann schon neu geschrieben.
   Das ist schwächer als in Woche 11 (Bauen in `kino_build`, Kopieren erst nach allen Prüfungen),
   siehe Entscheid E-12 in `docs/entscheide.md`.

## Lokal ausprobieren

```bash
cd transform
pip install -r requirements.txt
gcloud auth application-default login
DBT_PROJECT=daeng-gcp-leuenja2 dbt build --profiles-dir .
DBT_PROJECT=daeng-gcp-leuenja2 dbt build --profiles-dir . --vars '{test_fail: true}'   # Schranke
```
