-- Kino BI · Woche 12 · 50_lieferungen: simuliert die Lieferungen der Kinosysteme in die Landing Zone.
-- Daten sind simuliert (Woche 8), nicht echt. kino_raw wird nur gelesen.
--
-- Im Tutorial holt der Ingest-Job eine Datei von einer Webadresse. Unser Kino hat keine solche
-- Quelle: Kasse, Ticketing, Lager und Einkauf liefern CSV-Dateien. Diese Datei spielt die Systeme
-- und legt zwei Lieferungen als CSV in den Bucket, je ein Ordner pro Lieferdatum:
--   Lieferung 1, version=20261026: Bewegungsdaten bis und mit Sonntag 25.10.2026 (Lektion 1)
--   Lieferung 2, version=20261102: alle Daten bis 01.11.2026, entspricht kino_raw (Lektion 2)
-- Stammdaten (Produkte, Säle, Filme) und der Buchbestand sind in beiden Lieferungen vollständig.
-- Annahme Lieferung 1: Bestellungen mit Lieferdatum nach dem 25.10. gelten zum Stichtag als noch
-- nicht geliefert (Lieferdatum und Liefermenge leer).
-- Voraussetzung: Bucket daeng-gcp-leuenja2-raw (deploy/lektion1.sh). overwrite = wiederholbar.

SET @@location = 'europe-west6';

-- ===== Lieferung 1 (Lektion 1) =============================================================

EXPORT DATA OPTIONS (uri = 'gs://daeng-gcp-leuenja2-raw/landing/version=20261026/produkte-*.csv', format = 'CSV', header = TRUE, overwrite = TRUE) AS
SELECT * FROM `daeng-gcp-leuenja2.kino_raw.produkte`;
EXPORT DATA OPTIONS (uri = 'gs://daeng-gcp-leuenja2-raw/landing/version=20261026/saele-*.csv', format = 'CSV', header = TRUE, overwrite = TRUE) AS
SELECT * FROM `daeng-gcp-leuenja2.kino_raw.saele`;
EXPORT DATA OPTIONS (uri = 'gs://daeng-gcp-leuenja2-raw/landing/version=20261026/filme_startkalender-*.csv', format = 'CSV', header = TRUE, overwrite = TRUE) AS
SELECT * FROM `daeng-gcp-leuenja2.kino_raw.filme_startkalender`;
EXPORT DATA OPTIONS (uri = 'gs://daeng-gcp-leuenja2-raw/landing/version=20261026/lager_bestand_aktuell-*.csv', format = 'CSV', header = TRUE, overwrite = TRUE) AS
SELECT * FROM `daeng-gcp-leuenja2.kino_raw.lager_bestand_aktuell`;
EXPORT DATA OPTIONS (uri = 'gs://daeng-gcp-leuenja2-raw/landing/version=20261026/ticketing_vorstellungen-*.csv', format = 'CSV', header = TRUE, overwrite = TRUE) AS
SELECT * FROM `daeng-gcp-leuenja2.kino_raw.ticketing_vorstellungen` WHERE SAFE.PARSE_DATE('%Y-%m-%d', datum) <= DATE '2026-10-25';
EXPORT DATA OPTIONS (uri = 'gs://daeng-gcp-leuenja2-raw/landing/version=20261026/kiosk_pos_positionen-*.csv', format = 'CSV', header = TRUE, overwrite = TRUE) AS
SELECT * FROM `daeng-gcp-leuenja2.kino_raw.kiosk_pos_positionen` WHERE DATE(SAFE.PARSE_DATETIME('%Y-%m-%d %H:%M:%S', zeitstempel)) <= DATE '2026-10-25';
EXPORT DATA OPTIONS (uri = 'gs://daeng-gcp-leuenja2-raw/landing/version=20261026/lager_inventur_woechentlich-*.csv', format = 'CSV', header = TRUE, overwrite = TRUE) AS
SELECT * FROM `daeng-gcp-leuenja2.kino_raw.lager_inventur_woechentlich` WHERE SAFE.PARSE_DATE('%Y-%m-%d', datum) <= DATE '2026-10-25';
EXPORT DATA OPTIONS (uri = 'gs://daeng-gcp-leuenja2-raw/landing/version=20261026/bestellungen_lieferungen-*.csv', format = 'CSV', header = TRUE, overwrite = TRUE) AS
SELECT bestell_id, lieferant, produkt_id, bestelldatum, bestellmenge,
  IF(SAFE.PARSE_DATE('%Y-%m-%d', lieferdatum) > DATE '2026-10-25', NULL, lieferdatum) AS lieferdatum,
  IF(SAFE.PARSE_DATE('%Y-%m-%d', lieferdatum) > DATE '2026-10-25', NULL, liefermenge) AS liefermenge
FROM `daeng-gcp-leuenja2.kino_raw.bestellungen_lieferungen` WHERE SAFE.PARSE_DATE('%Y-%m-%d', bestelldatum) <= DATE '2026-10-25';

-- ===== Lieferung 2 (Lektion 2): vollständig, entspricht kino_raw ===========================
EXPORT DATA OPTIONS (uri = 'gs://daeng-gcp-leuenja2-raw/landing/version=20261102/produkte-*.csv', format = 'CSV', header = TRUE, overwrite = TRUE) AS
SELECT * FROM `daeng-gcp-leuenja2.kino_raw.produkte`;
EXPORT DATA OPTIONS (uri = 'gs://daeng-gcp-leuenja2-raw/landing/version=20261102/saele-*.csv', format = 'CSV', header = TRUE, overwrite = TRUE) AS
SELECT * FROM `daeng-gcp-leuenja2.kino_raw.saele`;
EXPORT DATA OPTIONS (uri = 'gs://daeng-gcp-leuenja2-raw/landing/version=20261102/filme_startkalender-*.csv', format = 'CSV', header = TRUE, overwrite = TRUE) AS
SELECT * FROM `daeng-gcp-leuenja2.kino_raw.filme_startkalender`;
EXPORT DATA OPTIONS (uri = 'gs://daeng-gcp-leuenja2-raw/landing/version=20261102/lager_bestand_aktuell-*.csv', format = 'CSV', header = TRUE, overwrite = TRUE) AS
SELECT * FROM `daeng-gcp-leuenja2.kino_raw.lager_bestand_aktuell`;
EXPORT DATA OPTIONS (uri = 'gs://daeng-gcp-leuenja2-raw/landing/version=20261102/ticketing_vorstellungen-*.csv', format = 'CSV', header = TRUE, overwrite = TRUE) AS
SELECT * FROM `daeng-gcp-leuenja2.kino_raw.ticketing_vorstellungen`;
EXPORT DATA OPTIONS (uri = 'gs://daeng-gcp-leuenja2-raw/landing/version=20261102/kiosk_pos_positionen-*.csv', format = 'CSV', header = TRUE, overwrite = TRUE) AS
SELECT * FROM `daeng-gcp-leuenja2.kino_raw.kiosk_pos_positionen`;
EXPORT DATA OPTIONS (uri = 'gs://daeng-gcp-leuenja2-raw/landing/version=20261102/lager_inventur_woechentlich-*.csv', format = 'CSV', header = TRUE, overwrite = TRUE) AS
SELECT * FROM `daeng-gcp-leuenja2.kino_raw.lager_inventur_woechentlich`;
EXPORT DATA OPTIONS (uri = 'gs://daeng-gcp-leuenja2-raw/landing/version=20261102/bestellungen_lieferungen-*.csv', format = 'CSV', header = TRUE, overwrite = TRUE) AS
SELECT * FROM `daeng-gcp-leuenja2.kino_raw.bestellungen_lieferungen`;
