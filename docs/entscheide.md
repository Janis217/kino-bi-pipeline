# Entscheide aus der Umsetzung

Die Pipeline (Woche 11 und 12) hat Claude umgesetzt. Diese Liste nennt jede Stelle, an der dabei etwas entschieden werden musste, das kein Auftrag vorgab. Das Team prüft jeden Punkt im Review und übernimmt ihn, ändert ihn oder verwirft ihn. Übernommene Punkte kommen ins Projektjournal.

Review: 24.11.2026, Janis (Pull Request #1). E-01 bis E-06 übernommen; F-01 und F-02 bleiben offen.
Review: 06.12.2026, Janis (Pull Requests #2 bis #4). E-07 bis E-14 übernommen, E-09 und E-13 als Annahmen; F-05 bleibt offen.

Status: **vorgeschlagen** = von Claude, noch nicht vom Team geprüft · **übernommen** · **offen** = braucht einen Fachentscheid.

## Technische Entscheide

### E-01 · Transformation in BigQuery statt in `deploy.py` · übernommen
Das Sternschema wurde bisher lokal in Python gebaut und fertig hochgeladen. Der Weg von roh zu Stern war in der GCP nicht sichtbar. Neu baut SQL in BigQuery das Sternschema aus `kino_raw` (Views in `kino_stg`, Prozedur `kino_ops.run_pipeline`).
**Warum:** Transformation nachvollziehbar und wiederholbar (Folie 8, Woche 10). Abgleich mit dem alten Stand: 0 abweichende Zeilen in allen 11 Tabellen (`docs/nachweise.md`).

### E-02 · Zeilenschlüssel der Kasse neu gebildet · übernommen
Früher: Hash der Zeilennummer in der CSV-Datei. Die Zeilennummer ist in `kino_raw` nicht gespeichert und deshalb aus BigQuery nicht rekonstruierbar. Neu: Hash aus Beleg, Zeit, Artikel, Menge, Betrag und laufender Nummer unter identischen Zeilen. Die Spalte `source_row_number` entfällt, neu gibt es `occurrence_no`.
**Warum:** Der Schlüssel hängt nicht mehr an der Reihenfolge der Datei; dieselbe Lieferung ergibt immer dieselben Schlüssel (geprüft in Nachweis 2).
**Folge:** Wer `sales_line_key` oder `source_row_number` irgendwo verwendet hat, muss nachziehen. In den drei Views von `kino_star` wird keines davon verwendet.

### E-03 · Zeilenschlüssel der Bestellungen neu gebildet · übernommen
Früher: Hash der Dateizeile. Neu: Hash der `bestell_id`.
**Warum:** Die `bestell_id` ist in den Daten eindeutig (bei jedem Lauf geprüft, Regel Q03). Ein fachlicher Schlüssel ist stabiler als eine Zeilennummer.

### E-04 · Erst bauen, dann prüfen, dann veröffentlichen · übernommen
Jeder Lauf baut in `kino_build`. Nach `kino_star` kopiert wird nur, wenn alle Pflichtprüfungen bestehen. Ein blockierter Lauf endet als Fehler und steht im Laufprotokoll.
**Warum:** Schlechte Daten erreichen die Analysen nie (Qualitätsschranke wie im Data Engineering Tutorial, Lektion 2). Getestet mit einer absichtlich fehlschlagenden Regel (Nachweis 3).

### E-05 · Regeln statt fester Zahlen · übernommen
Die früheren Prüfungen hatten die Zeilenzahlen fest eingetragen (16'148, 69, …) und wären mit jeder neuen Lieferung gescheitert. Die neuen Regeln vergleichen roh mit Stern und prüfen Schlüssel und Beziehungen; sie gelten auch für neue Lieferungen.

### E-06 · Umwandlungsfehler werden gezählt, nicht verschluckt · übernommen
Jede Staging-View zählt Felder, die im Rohwert gefüllt sind, aber nicht umgewandelt werden konnten (`cast_errors`). Pflichtregel Q02 verlangt 0. Ganzzahlen wie `540.0` werden zu 540; `540.5` gilt als Fehler, statt stillschweigend gerundet zu werden.

### E-07 · Projekt in Janis' Konto umgezogen · übernommen
Seit 06.12.2026 läuft die Pipeline im Projekt `daeng-gcp-leuenja2` statt `daeng-spengmik-y5go`. Kopiert wurde nur `kino_raw`; Staging, Prozedur, Sternschema und Würfel wurden aus dem Repo neu gebaut.
**Warum:** Arbeiten im eigenen Konto mit eigenem Education-Guthaben für Woche 12. Der Neuaufbau aus dem Code belegt zugleich die Wiederholbarkeit.
**Folge:** Die Projekt-ID ist in allen SQL-Dateien ersetzt. Mikes Projekt bleibt als Stand von Woche 11 erhalten.

### E-08 · Views und kino_star ins Repo aufgenommen · übernommen
Die drei Views in `kino_star` stammten aus `deploy.py` und fehlten im Repo; im neuen Projekt gab es sie darum nicht. Sie liegen jetzt in `sql/40_views.sql`. Ausserdem legen `00_setup.sql` und die Prozedur das Dataset `kino_star` an, falls es fehlt.
**Warum:** Ein neues Projekt muss sich vollständig aus dem Repo aufbauen lassen.

### E-09 · Lieferungen in einer Landing Zone statt Download · übernommen (Annahme)
Im Tutorial holt der Ingest-Job eine Datei von einer Webadresse. Unser Kino hat keine solche Quelle. `sql/50_lieferungen.sql` spielt darum die Kinosysteme: Es legt zwei Lieferungen als CSV in den Bucket `daeng-gcp-leuenja2-raw`, Ordner `landing/version=JJJJMMTT/`. Lieferung 1 (`20261026`) enthält die Bewegungsdaten bis 25.10.2026. Lieferung 2 (`20261102`) ist vollständig und entspricht `kino_raw`.
**Annahme (simuliert):** In Lieferung 1 gelten Bestellungen mit Lieferdatum nach dem 25.10. als noch nicht geliefert. Stammdaten und Buchbestand sind in beiden Lieferungen gleich.
**Warum:** So hat die Pipeline wie im Tutorial mehrere Versionen nebeneinander, und man sieht, dass dbt immer die neueste verarbeitet. `kino_raw` wird nur gelesen.

### E-10 · Neue Datasets nach dem Tutorial neben den kino_*-Datasets · übernommen
Die Container-Pipeline schreibt in `raw`, `checks`, `staging`, `intermediate` und `marts`. Die Datasets aus Woche 11 (`kino_raw`, `kino_stg`, `kino_build`, `kino_star`, `kino_ops`) bleiben unverändert stehen.
**Warum:** Gleiche Namen wie im Tutorial, damit Dozierende sich zurechtfinden. `kino_raw` darf nie verändert werden, und `kino_star` nur über `run_pipeline` (CLAUDE.md). Ob die Prozedur abgelöst wird, ist F-05.

### E-11 · Rechte pro Dataset statt im ganzen Projekt · übernommen
`ingest-sa` darf nur in `raw` schreiben und den Bucket lesen. `transform-sa` darf `raw` lesen und nur in `staging`, `intermediate` und `marts` schreiben. Im Tutorial bekommen beide `bigquery.dataEditor` auf das ganze Projekt.
**Warum:** Kein Job kann so `kino_raw` oder `kino_star` verändern. Das Prinzip der minimalen Rechte (Tutorial Lektion 1, Schritt 3) wird strenger umgesetzt.

### E-12 · Schranke in zwei Stufen · übernommen
1. Der Dataplex-Scan `pos-quality` prüft vor dbt die Kassendaten in `raw` (`checks/pos_quality.yaml`). Seine 6 Regeln entsprechen Q01, Q02 und Q07, also bereits übernommenen Pflichtregeln. Neue Regeln sind es nicht.
2. In dbt prüfen Q01, Q02 und die Testregel Q99 den Knoten `int_quality_gate`, an dem alle Tabellen in `marts` hängen. Scheitert eine, baut dbt `marts` nicht.

Q03 bis Q08 prüfen die fertigen Tabellen. Scheitert eine davon, endet der Job rot und der Alarm meldet es. Die Tabelle ist dann aber schon neu geschrieben.
**Warum:** So arbeitet `dbt build` im Tutorial. Das ist schwächer als E-04 (erst bauen, dann kopieren).
**Review 06.12.2026:** So übernommen. Die wichtigsten Fehler (leere oder nicht umwandelbare Lieferung) hält die Schranke vor dem Bauen auf; für den Rest meldet der Alarm den Fehler sofort. Ein Bauplatz wie in Woche 11 wäre ein eigenes Paket und ist nicht Pflicht.

### E-13 · Zeitplan Montag 07:00 · übernommen (Annahme)
Der Scheduler startet den Workflow jeden Montag um 07:00 (Europe/Zurich). Im Tutorial läuft er Montag und Donnerstag.
**Warum (Annahme):** Die Kinowoche endet am Sonntag, die Lieferung liegt am Montag bereit. Die Lieferdaten 26.10. und 02.11. sind Montage.

### E-14 · Partitionen ein Jahr statt 90 Tage · übernommen
Die Partitionen in `raw` verfallen 365 Tage nach dem Lieferdatum.
**Warum:** Mit 90 Tagen wäre Lieferung 1 am 24.01.2027 gelöscht. Das wäre vor Semesterende.

### E-15 · Reichweite als Näherung aus dem Buchbestand · übernommen (Janis, 14.12.2026)
`dash_reach` rechnet die Reichweite je Produkt als Buchbestand geteilt durch den durchschnittlichen Tagesverkauf der letzten 7 Kassentage. Das Signal unter 3 Tagen stammt aus der Antwortkarte DC-01. Im Dashboard ist die Zahl als Näherung beschriftet.
**Warum:** Der Buchbestand ist aktueller als die Zählung, die nur sonntags stattfindet.
**Grenzen, im Dashboard genannt:**
- Verkauf ist nicht Nachfrage (F-04).
- Der Buchbestand weicht oft von der Zählung ab (W07).
- Die Rechnung schaut zurück, nicht voraus auf Spitzentage.

### E-16 · Dashboard mit zwei Seiten · übernommen (Janis, 14.12.2026)
Seite 1 zeigt die Snack-Nachbestellung (DC-01: Reichweite, Besucher und Kioskverkauf, Lieferzeit, Belastbarkeit der Daten). Seite 2 zeigt Programm und Auslastung (DC-03). DC-02 (Personal) ist nicht dabei.
**Warum:** DC-01 ist die wichtigste Antwortkarte. DC-03 lässt sich mit den vorhandenen Daten ohne Annahmen zeigen. DC-02 bräuchte Zeitblöcke und Personaldaten, die es nicht gibt.

### E-17 · Kennzahlen in dbt, Darstellung in Looker Studio · vorgeschlagen
Die Kennzahlen des Dashboards rechnen vier dbt-Modelle (`dash_daily`, `dash_reach`, `dash_film`, `dash_status`) im Dataset `marts`. Looker Studio liest nur diese Tabellen und `v_supplier_lead_time` und rechnet höchstens Summen und Quotienten.
Neu sind die Tests D01 (Dashboard = Sternschema, ohne feste Zahlen) und D02 (Schlüssel). Beide sind als Pflicht vorgeschlagen; ob sie Pflicht oder Warnung sind, entscheidet das Team (CLAUDE.md).
**Warum:**
- Die Logik liegt geprüft im Repo.
- Der Montagslauf aktualisiert auch das Dashboard.
- Die Schranke schützt es.
- Looker Studio ist gratis, liest direkt aus BigQuery und lässt sich mit dem ZHAW-Konto teilen.

## Fachliche Punkte

### F-01 · Identische Kassenzeilen · offen
509 Kassenpositionen haben eine vollständig identische Vorgängerzeile (PR-02). Sie bleiben im Stern und sind als `is_identical_repeat` markiert. Ob es Doppelübertragungen sind (dann weglassen) oder zwei gleiche Artikel auf einem Beleg (dann zählen), kann nur das Kassensystem bzw. die Kioskleitung klären.
**Wer entscheidet:** Domänenrolle.

### F-02 · Ab wann stoppt ein Befund den Lauf? · offen
Die 11 Warnungen (W01–W11) messen die Befunde aus dem Profiling bei jedem Lauf neu, stoppen aber nichts. Ob zum Beispiel «mehr als 5 Vorstellungen über Kapazität» oder «mehr als 1 Spieltag ohne Kassendaten» eine Lieferung unbrauchbar macht, ist ein Fachentscheid. Er würde aus einer Warnung eine Pflichtregel mit Schwellenwert machen.
**Wer entscheidet:** Domänenrolle, mit Analyse-Rolle.

### F-03 · Popcorn ausserhalb des Nachbestell-Modells · übernommen (Projektentscheid)
`in_replenishment_scope = FALSE` für die Gruppe Popcorn, wie im Projekt entschieden (lagerfähige Snacks).

### F-04 · Verkäufe sind nicht Nachfrage · bekannt
`fact_sales` enthält nur erfüllte Verkäufe. Ausverkauf und verlorene Verkäufe sind nicht sichtbar (PR-06, Folie 21 Woche 10). Die Pipeline ändert daran nichts; sie macht die Lücke in `v_replenishment_readiness` sichtbar.

### F-05 · Prozedur run_pipeline durch die Container-Pipeline ablösen? · offen
Seit Woche 12 baut dbt dasselbe Sternschema in `marts`, das die Prozedur in `kino_star` baut. Der Abgleich steht in `docs/nachweise.md`. Bis zum Entscheid laufen beide. `kino_star` wird weiterhin nur über `run_pipeline` verändert.
**Wer entscheidet:** Team. Bei einer Ablösung müssten die Auswertungen (Würfel-Abfragen, Views) auf `marts` zeigen.
**Review 06.12.2026:** Bleibt offen. Beide Wege laufen bis Semesterende parallel.

