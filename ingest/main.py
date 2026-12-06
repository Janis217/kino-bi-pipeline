"""Ingest-Job Kino: lädt eine Lieferung aus der Landing Zone roh nach BigQuery.

Nach dem Vorbild von ingest/main.py im Data-Engineering-Tutorial (Lektion 1). Unterschied:
Unsere Quelle ist kein Download, sondern eine Lieferung der Kinosysteme (Kasse, Ticketing,
Lager, Einkauf) als CSV-Dateien im Bucket, Ordner landing/version=YYYYMMDD/.
Die Daten sind simuliert (Woche 8), nicht echt.

Die zwei Schritte stehen in main().
"""

import csv
import io
import os
import re
import sys

from google.cloud import bigquery, storage

DATASET = os.environ.get("DATASET", "raw")
LOCATION = os.environ.get("LOCATION", "europe-west6")
# Leer = die neueste Lieferung im Bucket. Gesetzt = genau diese Lieferung (zum Nachladen).
VERSION = os.environ.get("VERSION", "")

# Die acht Quelltabellen, gleiche Namen wie in kino_raw.
TABLES = [
    "produkte",
    "saele",
    "filme_startkalender",
    "ticketing_vorstellungen",
    "kiosk_pos_positionen",
    "lager_bestand_aktuell",
    "lager_inventur_woechentlich",
    "bestellungen_lieferungen",
]

# Die Frist zählt ab dem Datum der Partition (dem Lieferdatum). Ein Jahr statt 90 Tage wie im
# Tutorial, damit die simulierten Lieferungen vom Herbst 2026 bis Semesterende erhalten bleiben.
PARTITION_EXPIRATION_MS = 365 * 24 * 60 * 60 * 1000


def log(message):
    # flush, damit die Zeile sofort in Cloud Logging erscheint.
    print(message, flush=True)


def find_version(bucket):
    """Schritt 1: welche Lieferung laden? Die gesetzte oder die neueste im Bucket."""
    if VERSION:
        if not re.fullmatch(r"\d{8}", VERSION):
            sys.exit(f"VERSION muss YYYYMMDD sein, nicht {VERSION!r}")
        return VERSION
    versions = set()
    for blob in bucket.list_blobs(prefix="landing/version="):
        match = re.match(r"landing/version=(\d{8})/", blob.name)
        if match:
            versions.add(match.group(1))
    if not versions:
        sys.exit(f"Keine Lieferung in gs://{bucket.name}/landing/")
    return max(versions)


def column_names(bucket, version, table):
    """Spaltennamen aus der Kopfzeile der ersten Datei dieser Tabelle."""
    blobs = sorted(bucket.list_blobs(prefix=f"landing/version={version}/{table}-"), key=lambda b: b.name)
    if not blobs:
        # Eine fehlende Datei soll den Lauf stoppen, nicht still eine Tabelle auslassen.
        sys.exit(f"Lieferung {version}: keine Datei für {table}")
    with blobs[0].open("r", encoding="utf-8-sig") as f:
        header = f.readline()
    return [re.sub(r"[^A-Za-z0-9_]", "_", col.strip()) for col in next(csv.reader(io.StringIO(header)))]


def load_table(bq, uri, table_id, columns):
    job_config = bigquery.LoadJobConfig(
        source_format=bigquery.SourceFormat.CSV,
        skip_leading_rows=1,
        encoding="UTF-8",
        # Alles STRING: die Rohschicht hält fest, was kam; Typen setzt erst dbt in staging.
        schema=[bigquery.SchemaField(column, "STRING") for column in columns],
        # Ersetzt nur die Partition dieser Lieferung. Ein zweiter Lauf erzeugt keine Duplikate.
        write_disposition=bigquery.WriteDisposition.WRITE_TRUNCATE,
        # Eine neue Spalte in einer künftigen Lieferung kommt dazu, statt den Lauf abzubrechen.
        schema_update_options=[bigquery.SchemaUpdateOption.ALLOW_FIELD_ADDITION],
        time_partitioning=bigquery.TimePartitioning(
            type_=bigquery.TimePartitioningType.DAY,
            expiration_ms=PARTITION_EXPIRATION_MS,
        ),
    )
    job = bq.load_table_from_uri(uri, table_id, job_config=job_config, location=LOCATION)
    job.result()
    return job.output_rows


def main():
    bq = bigquery.Client()
    bucket_name = os.environ.get("BUCKET", f"{bq.project}-raw")
    bucket = storage.Client(project=bq.project).bucket(bucket_name)

    # Schritt 1: Lieferung bestimmen
    version = find_version(bucket)
    log(f"Lieferung {version} aus gs://{bucket_name}/landing/version={version}/")

    # Schritt 2: jede Tabelle in ihre Partition laden. Das Dataset legt deploy/lektion1.sh an;
    # ingest-sa darf nur in raw schreiben, keine Datasets anlegen.
    for table in TABLES:
        columns = column_names(bucket, version, table)
        # Der Stern fasst alle Teildateien zusammen, falls der Export eine Tabelle aufgeteilt hat.
        uri = f"gs://{bucket_name}/landing/version={version}/{table}-*.csv"
        rows = load_table(bq, uri, f"{bq.project}.{DATASET}.{table}${version}", columns)
        log(f"{table}${version}  {rows} Zeilen")

    # Kein except: ein Fehler beendet den Job mit Exit-Code ungleich null, der Alarm meldet es.
    log(f"Fertig: Lieferung {version} in {bq.project}.{DATASET}")


if __name__ == "__main__":
    main()
