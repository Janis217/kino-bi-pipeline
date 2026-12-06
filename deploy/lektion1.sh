#!/usr/bin/env bash
# Kino BI · Woche 12 · Lektion 1 des Data-Engineering-Tutorials: Daten rein, wiederholbar.
# In Cloud Shell aus dem Repo-Ordner ausführen, in zwei Teilen:
#   bash deploy/lektion1.sh vorbereiten   # Bucket, Datasets, Service-Konten, Rechte
#   (dazwischen: Lieferung 1 in die Landing Zone, Teil 1 von sql/50_lieferungen.sql)
#   bash deploy/lektion1.sh deployen      # Ingest-Container bauen, laufen lassen, Zeitplan, Scan
# Jeder Befehl ist wiederholbar: was schon existiert, wird übersprungen.
set -euo pipefail

PROJECT=$(gcloud config get-value project 2>/dev/null)
REGION=europe-west6
BUCKET="${PROJECT}-raw"
INGEST_SA="ingest-sa@${PROJECT}.iam.gserviceaccount.com"
SCHEDULER_SA="scheduler-sa@${PROJECT}.iam.gserviceaccount.com"
PROJECT_NUMBER=$(gcloud projects describe "$PROJECT" --format='value(projectNumber)')

step() { echo; echo "=== $* ==="; }

create_sa() {  # name, Anzeigename
  gcloud iam service-accounts describe "$1@${PROJECT}.iam.gserviceaccount.com" >/dev/null 2>&1 \
    || gcloud iam service-accounts create "$1" --display-name="$2"
}

grant_dataset() {  # Rolle, Dataset, Mitglied. Recht nur auf diesem Dataset, nicht im ganzen Projekt.
  bq query --quiet --use_legacy_sql=false --location="$REGION" \
    "GRANT \`$1\` ON SCHEMA \`${PROJECT}.$2\` TO '$3'" >/dev/null
}

vorbereiten() {
  step "APIs"
  gcloud services enable run.googleapis.com cloudbuild.googleapis.com artifactregistry.googleapis.com \
    cloudscheduler.googleapis.com dataplex.googleapis.com iam.googleapis.com

  step "Bucket gs://${BUCKET} (Landing Zone)"
  gcloud storage buckets describe "gs://${BUCKET}" >/dev/null 2>&1 \
    || gcloud storage buckets create "gs://${BUCKET}" --location="$REGION" --uniform-bucket-level-access

  step "Datasets raw und checks"
  for ds in raw checks; do
    bq show "${PROJECT}:${ds}" >/dev/null 2>&1 || bq mk --location="$REGION" --dataset "${PROJECT}:${ds}"
  done

  step "Service-Konto ingest-sa: liest den Bucket, schreibt nur in raw"
  create_sa ingest-sa "Ingest-Job Kino"
  sleep 10  # ein neues Konto ist erst nach ein paar Sekunden überall bekannt
  gcloud projects add-iam-policy-binding "$PROJECT" --member="serviceAccount:${INGEST_SA}" \
    --role=roles/bigquery.jobUser --condition=None --quiet >/dev/null
  grant_dataset roles/bigquery.dataEditor raw "serviceAccount:${INGEST_SA}"
  gcloud storage buckets add-iam-policy-binding "gs://${BUCKET}" --member="serviceAccount:${INGEST_SA}" \
    --role=roles/storage.objectViewer >/dev/null

  step "Cloud Build darf Container bauen (wie im Tutorial)"
  gcloud projects add-iam-policy-binding "$PROJECT" \
    --member="serviceAccount:${PROJECT_NUMBER}-compute@developer.gserviceaccount.com" \
    --role=roles/run.builder --condition=None --quiet >/dev/null
  gcloud artifacts repositories describe cloud-run-source-deploy --location="$REGION" >/dev/null 2>&1 \
    || gcloud artifacts repositories create cloud-run-source-deploy --repository-format=docker --location="$REGION"

  step "Dataplex Service Agent"
  gcloud beta services identity create --service=dataplex.googleapis.com >/dev/null

  echo; echo "FERTIG vorbereiten"
}

deployen() {
  step "Ingest-Container bauen und als Cloud-Run-Job ingest-kino deployen"
  gcloud run jobs deploy ingest-kino --source ingest --region "$REGION" --quiet \
    --service-account="$INGEST_SA" --memory=512Mi --cpu=1 --task-timeout=15m --max-retries=0

  step "Erster Lauf"
  gcloud run jobs execute ingest-kino --region "$REGION" --wait

  step "Zeitplan: jeden Montag 07:00, Konto scheduler-sa darf nur diesen Job starten"
  create_sa scheduler-sa "Scheduler Kino"
  sleep 10
  gcloud run jobs add-iam-policy-binding ingest-kino --region="$REGION" \
    --member="serviceAccount:${SCHEDULER_SA}" --role=roles/run.invoker >/dev/null
  gcloud scheduler jobs describe ingest-kino-schedule --location="$REGION" >/dev/null 2>&1 \
    || gcloud scheduler jobs create http ingest-kino-schedule --location="$REGION" \
      --schedule="0 7 * * 1" --time-zone="Europe/Zurich" \
      --uri="https://run.googleapis.com/v2/projects/${PROJECT}/locations/${REGION}/jobs/ingest-kino:run" \
      --http-method=POST --oauth-service-account-email="$SCHEDULER_SA"

  step "Zweiter Lauf, diesmal über den Zeitplan (gleiche Lieferung, darf nichts verdoppeln)"
  gcloud scheduler jobs run ingest-kino-schedule --location="$REGION"
  sleep 90

  step "Qualitätsscan pos-quality auf raw.kiosk_pos_positionen"
  gcloud dataplex datascans describe pos-quality --location="$REGION" >/dev/null 2>&1 \
    || gcloud dataplex datascans create data-quality pos-quality --location="$REGION" \
      --data-source-resource="//bigquery.googleapis.com/projects/${PROJECT}/datasets/raw/tables/kiosk_pos_positionen" \
      --data-quality-spec-file=checks/pos_quality.yaml
  gcloud dataplex datascans run pos-quality --location="$REGION"

  step "Läufe des Jobs"
  gcloud run jobs executions list --job ingest-kino --region "$REGION" --limit 5

  echo; echo "FERTIG deployen"
}

"${1:?Teil angeben: vorbereiten oder deployen}"
