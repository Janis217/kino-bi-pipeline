# Kino-BI-Pipeline

Team Data-Miners (Team 2), Modul Business Intelligence HS 2026, ZHAW.
Fall: Kino mit mehreren Sälen, Entscheidung «Snack-Nachbestellung vor Spitzentagen» (DC-01).

> **Die Daten sind simuliert** (Datenbasis Woche 8, 07.09.–01.11.2026), keine echten Kino-Daten.
> Sie liegen nur in BigQuery, nicht in diesem Repo.

## Wo was liegt

| Ort | Inhalt |
|---|---|
| **Dieses Repo** | Code (SQL), Entscheide, Nachweise, Arbeitspakete als Issues, Änderungen als Pull Requests |
| **Google Cloud** (`daeng-gcp-leuenja2`, `europe-west6`) | Daten und Ausführung: BigQuery-Datasets, Prozedur, Prüfergebnisse |

Code aus dem Repo kommt nicht automatisch in die GCP: Nach einem Merge wird das geänderte SQL in BigQuery ausgeführt (heute von Hand bzw. über den BigQuery-Connector).

## Was läuft (Woche 12): Container-Pipeline nach dem Data-Engineering-Tutorial

Seit Woche 12 läuft die Pipeline als getrennte Docker-Container, gesteuert von einem Workflow, wie in Lektion 1 und 2 des Tutorials:

```
Kinosysteme liefern CSV  →  gs://daeng-gcp-leuenja2-raw/landing/version=JJJJMMTT/   Landing Zone (sql/50_lieferungen.sql simuliert das)
        │
Cloud Scheduler, Montag 07:00  →  Workflow kino-pipeline  (pipeline/workflow.yaml)
        │
        ├─ 1. Cloud-Run-Job ingest-kino     (ingest/, Docker)  lädt die neueste Lieferung nach raw, eine Partition pro Lieferung
        ├─ 2. Dataplex-Scan pos-quality     (checks/)          prüft die Kassendaten in raw, Ergebnis in checks.pos_quality
        ├─ 3. Schranke                                          Scan nicht bestanden → Workflow stoppt, dbt läuft nicht
        └─ 4. Cloud-Run-Job transform-kino  (transform/, dbt)  staging → intermediate → marts, 35 Pflichtregeln + 11 Warnungen als Tests
        │
Alarm (pipeline/alert-policy.yaml): E-Mail, sobald ein Job oder der Workflow scheitert
```

Jeder Teil hat ein eigenes Service-Konto mit minimalen Rechten (`ingest-sa`, `transform-sa`, `workflow-sa`, `scheduler-sa`). Aufsetzen in Cloud Shell mit `deploy/lektion1.sh` und `deploy/lektion2.sh`, die Ergebnisse stehen in `docs/nachweise.md`, die Entscheide (E-09 bis E-14, F-05) in `docs/entscheide.md`.

## Dashboard (Woche 13)

Looker Studio liest die Tabellen `marts.dash_daily`, `marts.dash_reach`, `marts.dash_film`, `marts.dash_status` und die View `marts.v_supplier_lead_time`. Die Kennzahlen rechnet dbt (`transform/models/dashboard/`), darum ist das Dashboard nach jedem Montagslauf aktuell und durch dieselbe Schranke geschützt. Seite 1: Snack-Nachbestellung (DC-01), Seite 2: Programm und Auslastung (DC-03). Entscheide E-15 bis E-17, Nachweise in `docs/nachweise.md`. Der Bericht liegt in Data Studio im Konto des Teams; den Link teilen wir nur mit Personen, die ihn sehen sollen.

## Woche 11: Prozedur in BigQuery (läuft weiterhin, siehe F-05)

Ein Aufruf baut Sternschema und OLAP-Würfel aus den Rohdaten neu, prüft sie und veröffentlicht sie nur, wenn alle Pflichtprüfungen bestehen:

```sql
CALL `daeng-gcp-leuenja2.kino_ops.run_pipeline`(TRUE, FALSE);   -- bauen, prüfen, veröffentlichen
CALL `daeng-gcp-leuenja2.kino_ops.run_pipeline`(FALSE, FALSE);  -- nur bauen und prüfen
CALL `daeng-gcp-leuenja2.kino_ops.run_pipeline`(TRUE, TRUE);    -- Test: die Schranke muss blockieren
```

```
kino_raw    8 Tabellen, Text, so wie geliefert            Ingestion (Woche 8)
  ↓
kino_stg    8 Views: Datentypen, Flags, Umwandlungsfehler  Transformation
  ↓
kino_build  5 Dimensionen, 5 Fakten, Würfel                Transformation, bei jedem Lauf ersetzt
  ↓
Prüfungen   35 Pflicht + 11 Warnungen → kino_ops.dq_results  automatisierte Prüfungen
  ↓ Schranke: nur bei 0 gescheiterten Pflichtprüfungen
kino_star   Sternschema + Würfel, das die Analysen nutzen   Serving
            + Eintrag in kino_ops.pipeline_runs              Laufprotokoll
```

## Ordner

| Pfad | Inhalt |
|---|---|
| `sql/00_setup.sql` | Datasets `kino_stg`, `kino_build`, `kino_ops`; Tabellen für Laufprotokoll und Prüfergebnisse |
| `sql/10_staging.sql` | Funktion `to_int` und 8 Staging-Views |
| `sql/20_run_pipeline.sql` | Prozedur `kino_ops.run_pipeline`: bauen, prüfen, Schranke, Protokoll |
| `sql/30_nachweise.sql` | Abgleich mit dem alten Stand, zweiter Lauf, Test der Schranke |
| `sql/40_views.sql` | drei Auswertungs-Views auf `kino_star` |
| `sql/50_lieferungen.sql` | simuliert zwei Lieferungen der Kinosysteme in die Landing Zone (Woche 12) |
| `ingest/` | Ingest-Container: Landing Zone → `raw` |
| `checks/pos_quality.yaml` | Regeln des Dataplex-Scans auf den Kassendaten |
| `transform/` | dbt-Projekt: `raw` → `staging` → `intermediate` → `marts`, mit allen Prüfregeln als Tests |
| `pipeline/` | Workflow und Alarmrichtlinie |
| `deploy/` | Befehle für Cloud Shell, Lektion 1 und 2 |
| `docs/entscheide.md` | Entscheide aus der Umsetzung, offene Fachfragen |
| `docs/nachweise.md` | Ergebnisse der Nachweise mit Datum |
| `.github/ISSUE_TEMPLATE/paket.yml` | Vorlage für ein Arbeitspaket (5 Felder) |
| `CLAUDE.md` | Arbeitsregeln für den Coding-Agenten |

Neu aufsetzen: `kino_raw` laden, dann `00` → `10` → `20` in BigQuery ausführen, `CALL run_pipeline(TRUE, FALSE)`, danach `40`. Alle Anweisungen sind wiederholbar (`IF NOT EXISTS`, `OR REPLACE`).

## Projektwechsel

Bis 05.12.2026 lief alles im Projekt `daeng-spengmik-y5go` (Mike). Am 06.12.2026 wurde das Projekt nach `daeng-gcp-leuenja2` (Janis) umgezogen: kopiert wurden nur die Rohdaten `kino_raw`, alles andere wurde aus diesem Repo neu gebaut. Ergebnis siehe `docs/nachweise.md`.

## Arbeitsweise

Nach dem Tutorial «ds-projekt-2026» (V. Pechtor): Ein Arbeitspaket beginnt als Issue mit der Vorlage **Paket**, das eine Person schreibt, bevor gearbeitet wird. Jede Änderung kommt über einen Branch und einen Pull Request nach `main`. Im Review wird geprüft, ob die Änderung das Issue erfüllt und welche Entscheide der Agent selbst getroffen hat (`docs/entscheide.md`).

## Nicht dabei

Die optionalen Kapitel des Tutorials: Lektion 3 (LLM für unstrukturierten Text), Lektion 4 (Agent zur Fehlersuche) und Lektion 5 (Infrastructure as Code mit Terraform, Airflow).
