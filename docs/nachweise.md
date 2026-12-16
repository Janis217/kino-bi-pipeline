# Nachweise

Ausgeführt am 24.11.2026 in `daeng-spengmik-y5go` mit `sql/30_nachweise.sql`. Wiederholbar; ändert nichts an `kino_star`.

## Erwartung, vor dem Lauf festgehalten

1. Der SQL-Bau ergibt dieselben Zeilen wie das bisherige, von `deploy.py` hochgeladene `kino_star`, ausser den bewusst neu gebildeten Zeilenschlüsseln (E-02, E-03).
2. Ein zweiter Lauf auf denselben Rohdaten ergibt dieselben Tabellen, Schlüssel eingeschlossen.
3. Wird Veröffentlichen verlangt und scheitert eine Pflichtregel, bleibt `kino_star` unverändert und der Lauf steht als BLOCKED im Protokoll.

## Ergebnis

### 1 · Neu = alt: bestanden
| Tabelle | Zeilen | abweichende Zeilen | verglichen |
|---|---:|---:|---|
| dim_date | 69 | 0 | alle Spalten |
| dim_product | 9 | 0 | alle Spalten |
| dim_auditorium | 9 | 0 | alle Spalten |
| dim_film | 7 | 0 | alle Spalten |
| dim_supplier | 2 | 0 | alle Spalten |
| fact_sales | 16'148 | 0 | alle ausser Zeilenschlüssel |
| fact_screening | 1'440 | 0 | alle Spalten |
| fact_inventory_count | 56 | 0 | alle Spalten |
| fact_inventory_snapshot | 8 | 0 | alle Spalten |
| fact_order_delivery | 112 | 0 | alle ausser Zeilenschlüssel |
| cube_sales_monthly | 100 | 0 | alle ausser Bauzeitpunkt |

### 2 · Wiederholbarkeit: bestanden
SHA-256 über alle Zeilen von 8 Tabellen vor und nach einem zweiten Lauf: alle 8 identisch.

### 3 · Schranke: bestanden
Lauf mit `run_pipeline(TRUE, TRUE)`: Status BLOCKED, gescheitert nur `Q99-test`, 0 geänderte Tabellen in `kino_star`. Meldung: «Pipeline blockiert: 1 Pflichtprüfung(en) nicht bestanden. kino_star unverändert.»

## Prüfregeln im normalen Lauf

35 Pflichtregeln, alle bestanden. 11 Warnungen, die die Befunde aus dem Profiling-Bericht (Woche 8) neu messen. Sie treffen dieselben Werte:

| Regel | Befund | gemessen | Profiling Woche 8 |
|---|---|---:|---|
| W01 | identische Kassenzeilen | 509 | PR-02: 509 |
| W02 | Stornos | 25 | PR-03: 25 |
| W03 | Artikel ohne Stammdaten | 12 | PR-04: 12 (P99) |
| W04 | Spieltage ohne Kassendaten | 1 | PR-05: 1 (29.09.) |
| W05 | Vorstellungen über Kapazität | 4 | PR-07: 4 |
| W06 | Inventur ohne Zählung | 4 | PR-10: 7 % von 56 |
| W07 | Zählung ≠ verbucht | 39 von 52 | PR-11: 75 % |
| W08 | Bestellung ohne Lieferdatum oder -menge | 17 | PR-14: 16 ohne Lieferdatum (+1 ohne Menge) |
| W09 | Lieferzeit ≤ 0 Tage | 1 | PR-15: 1 |
| W10 | Teillieferungen | 12 | PR-16: 12 |
| W11 | Bestand ohne Historie | ja | PR-13 |

## Projektumzug 06.12.2026: Neuaufbau aus dem Repo

Ausgeführt in `daeng-gcp-leuenja2` als `leuenja2@students.zhaw.ch`.

**Erwartung:** Nach dem Kopieren von `kino_raw` und dem Neuaufbau aus `sql/` ergibt die Pipeline dasselbe Sternschema wie in `daeng-spengmik-y5go`.

| Prüfung | Ergebnis |
|---|---|
| `kino_raw` kopiert: Zeilen je Tabelle alt = neu (8 Tabellen) | bestanden; Kassentabelle zusätzlich Fingerabdruck identisch |
| `run_pipeline(TRUE, FALSE)` | SUCCEEDED, 35/35 Pflichtregeln, 11 Warnungen, veröffentlicht |
| Fingerabdruck (SHA-256 über alle Zeilen) von 8 Tabellen in `kino_star` gegenüber dem Lauf vom 24.11.2026 in Mikes Projekt | alle 8 identisch |
| Views (`40_views.sql`): Zeilen und Kennzahl | `v_daily_product_sales` 451 Zeilen / 16'098 Stück; `v_replenishment_readiness` 392 / 52 gezählt; `v_supplier_lead_time` 2 / 112 Bestellungen, wie bisher |

Die Daten sind simuliert.

## Woche 12, 06.12.2026: Container-Pipeline nach Lektion 1 und 2 des Data-Engineering-Tutorials

Ausgeführt in `daeng-gcp-leuenja2` (Cloud Shell und BigQuery-Connector, Konto `leuenja2@students.zhaw.ch`). Die Daten sind simuliert.

### Lektion 1: Daten rein, wiederholbar

**Erwartung:** Der Ingest-Job lädt Lieferung 1 unverändert nach `raw`. Ein zweiter Lauf über den Zeitplan ersetzt die Partition, statt Zeilen anzuhängen. Der Scan besteht.

| Prüfung | Ergebnis |
|---|---|
| `ingest-kino` erster Lauf (von Hand) und zweiter Lauf (über `ingest-kino-schedule`, Konto `scheduler-sa`) | beide erfolgreich |
| Zeilen in `raw`, Partition `20261026`, nach zwei Läufen | Kasse 13'946, Vorstellungen 1'260, Inventur 49, Bestellungen 98, Stammdaten unverändert; keine Verdoppelung |
| Kasse in `raw` = `kino_raw` bis 25.10. (Fingerabdruck SHA-256 über alle Zeilen) | identisch |
| Dataplex-Scan `pos-quality`, 6 Regeln | 6/6 bestanden, Ergebnis in `checks.pos_quality` |

### Lektion 2: Von den Rohdaten zur Antwort

**Erwartung:** Nach Lieferung 2 liegen zwei Partitionen in `raw`, und dbt verarbeitet nur die neueste. Das Ergebnis in `marts` ist dasselbe Sternschema wie `kino_star` aus Woche 11. Die Schranke hält.

| Prüfung | Ergebnis |
|---|---|
| `raw` nach Lieferung 2 | je Tabelle zwei Partitionen, `20261026` und `20261102` (Kasse 13'946 und 16'148) |
| `transform-kino` (dbt build), 83 Knoten | alle Pflichttests bestanden, 11 Warnungen mit denselben Werten wie Woche 11 (W01 509, W02 25, W03 12, W04 1, W05 4, W06 4, W07 39, W08 17, W09 1, W10 12, W11 ja) |
| Abgleich `marts` gegen `kino_star` (`sql/60_abgleich_marts.sql`), 10 Tabellen, Würfel, 3 Views | 0 abweichende Zeilen in allen 14 Objekten (z. B. `fact_sales` 16'148, `cube_sales_monthly` 100, `v_daily_product_sales` 451) |
| Schranke in dbt: eine Execution mit `KINO_TEST_FAIL=true` | Job scheitert an `q99_gate_test`, alle marts übersprungen, Änderungszeit aller Tabellen in `marts` unverändert |
| Workflow `kino-pipeline` (Ingest → Scan → Schranke → dbt) | zweimal SUCCEEDED, Scan `passed: true`; danach `fact_sales` und Würfel weiterhin identisch mit `kino_star` |
| Alarm | Richtlinie «kino-pipeline fehlgeschlagen» aktiv, E-Mail-Kanal angelegt; Test: `ingest-kino` mit `VERSION=19990101` scheitert wie erwartet (E-Mail folgt nach etwa 5 Minuten) |
| Zeitplan | `kino-pipeline-schedule` jeden Montag 07:00 Europe/Zurich; `ingest-kino-schedule` gelöscht |

**Gefunden und behoben:**
- Der erste Schrankentest zeigte, dass dbt die marts trotz gescheiterter Testregel neu baute. Ein Test an mehreren Modellen blockiert in dbt nur Modelle, die von allen abhängen. Neu prüfen Q01, Q02 und Q99 den einen Knoten `int_quality_gate`, an dem alle marts hängen (E-12). Danach hielt die Schranke.
- Der erste Workflow-Lauf scheiterte mit `AuthError`, weil die Rechte von `workflow-sa` noch nicht überall galten. Der zweite Lauf war erfolgreich, und `deploy/lektion2.sh` wartet jetzt 60 Sekunden nach dem Vergeben der Rechte.

### Woche-11-Nachweise nach der Änderung an `sql/` (CLAUDE.md)

`30_nachweise.sql`, Nachweise 2 und 3: Der zweite Lauf ergibt identische Fingerabdrücke. Der Test der Schranke endet blockiert, mit 0 geänderten Tabellen in `kino_star`. Nachweis 1 vergleicht mit dem Stand vor der ersten Veröffentlichung in Mikes Projekt (Spalte `source_row_number`) und lässt sich im neuen Projekt nicht mehr ausführen; an seiner Stelle steht hier der Abgleich `marts` gegen `kino_star`.

## Woche 13: Dashboard

**Erwartung:** Die Kennzahlen des Dashboards stimmen mit dem Sternschema überein, und die Schranke schützt auch die `dash_*`-Tabellen.

| Prüfung | Ergebnis |
|---|---|
| `dbt build` vom Branch `dashboard` (Cloud Shell, 93 Knoten) | PASS 82, WARN 11, ERROR 0, SKIP 0; die 11 Warnungen wie in Woche 12 |
| `d01_dashboard_reconciles` | 0 Zeilen: Kioskstück, Kioskumsatz und Besucher in `dash_daily` gleich wie im Stern, Tickets in `dash_film` gleich wie im Stern, `dash_film` eindeutig je Film und Woche, `dash_reach` hat so viele Zeilen wie Produkte im Umfang, `dash_status` eine Zeile |
| `d02` (eindeutig, nicht leer, Beziehung zu `dim_product`) | bestanden |
| Zeilen | `dash_daily` 56 Tage, `dash_reach` 7 Produkte, `dash_film` 33 Film-Wochen, `dash_status` 1 |
| Reichweite (Stand Lieferung 2026-11-02) | 5,1 bis 15,3 Tage, kein Produkt unter 3 Tagen |
| Bericht in Data Studio, 2 Seiten | Seite 1 Snack-Nachbestellung (DC-01), Seite 2 Programm und Auslastung (DC-03); Werte gleich wie in BigQuery (z. B. Besucher 28'939, Kioskumsatz CHF 88'494, Auslastung «Titan Rising» 24,97 %) |

**Deploy (16.12.2026):** `bash deploy/lektion2.sh transform` von `main` (Commit `df480a1`). Ausführung `transform-kino-zmd2k` erfolgreich; danach alle `dash_*`-Tabellen und `fact_sales` um 08:35 neu gebaut, Zeilen unverändert (56, 7, 33, 1). Ab dem Montagslauf vom 21.12. baut der Zeitplan die Dashboard-Tabellen mit.
