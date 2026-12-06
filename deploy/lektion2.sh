#!/usr/bin/env bash
# Kino BI · Woche 12 · Lektion 2 des Data-Engineering-Tutorials: von den Rohdaten zur Antwort, jede Woche.
# In Cloud Shell aus dem Repo-Ordner ausführen, Teil für Teil:
#   (vorher: Lieferung 2 in die Landing Zone, Teil 2 von sql/50_lieferungen.sql)
#   bash deploy/lektion2.sh lieferung2             # Ingest lädt die zweite Lieferung
#   bash deploy/lektion2.sh transform              # dbt-Container bauen, deployen, laufen lassen
#   bash deploy/lektion2.sh schranke               # Testregel Q99 scheitert absichtlich, marts bleibt
#   bash deploy/lektion2.sh workflow               # Workflow ingest -> Scan -> Schranke -> dbt
#   bash deploy/lektion2.sh zeitplan               # Scheduler startet den Workflow statt nur den Ingest
#   bash deploy/lektion2.sh alarm ADRESSE@zhaw.ch  # E-Mail-Kanal, Alarmrichtlinie, Fehlschlag zum Test
# Die E-Mail-Adresse steht nur im Befehl, nicht im Repo (das Repo ist öffentlich).
set -euo pipefail

PROJECT=$(gcloud config get-value project 2>/dev/null)
REGION=europe-west6
TRANSFORM_SA="transform-sa@${PROJECT}.iam.gserviceaccount.com"
WORKFLOW_SA="workflow-sa@${PROJECT}.iam.gserviceaccount.com"
SCHEDULER_SA="scheduler-sa@${PROJECT}.iam.gserviceaccount.com"

step() { echo; echo "=== $* ==="; }

create_sa() {
  gcloud iam service-accounts describe "$1@${PROJECT}.iam.gserviceaccount.com" >/dev/null 2>&1 \
    || { gcloud iam service-accounts create "$1" --display-name="$2"; sleep 10; }
}

grant_dataset() {  # Rolle, Dataset, Mitglied: Recht nur auf diesem Dataset
  bq query --quiet --use_legacy_sql=false --location="$REGION" \
    "GRANT \`$1\` ON SCHEMA \`${PROJECT}.$2\` TO '$3'" >/dev/null
}

lieferung2() {
  step "Ingest lädt die neueste Lieferung (version=20261102)"
  gcloud run jobs execute ingest-kino --region "$REGION" --wait
  bq query --quiet --use_legacy_sql=false --location="$REGION" \
    'SELECT table_name, partition_id, total_rows FROM raw.INFORMATION_SCHEMA.PARTITIONS ORDER BY 1, 2'
  echo; echo "FERTIG lieferung2"
}

transform() {
  step "Datasets staging, intermediate, marts"
  for ds in staging intermediate marts; do
    bq show "${PROJECT}:${ds}" >/dev/null 2>&1 || bq mk --location="$REGION" --dataset "${PROJECT}:${ds}"
  done

  step "Service-Konto transform-sa: liest raw, schreibt nur staging, intermediate, marts"
  create_sa transform-sa "Transform-Job Kino (dbt)"
  gcloud projects add-iam-policy-binding "$PROJECT" --member="serviceAccount:${TRANSFORM_SA}" \
    --role=roles/bigquery.jobUser --condition=None --quiet >/dev/null
  grant_dataset roles/bigquery.dataViewer raw "serviceAccount:${TRANSFORM_SA}"
  for ds in staging intermediate marts; do
    grant_dataset roles/bigquery.dataEditor "$ds" "serviceAccount:${TRANSFORM_SA}"
  done

  step "dbt-Container bauen und als Cloud-Run-Job transform-kino deployen"
  gcloud run jobs deploy transform-kino --source transform --region "$REGION" --quiet \
    --service-account="$TRANSFORM_SA" --memory=1Gi --cpu=1 --task-timeout=20m --max-retries=0 \
    --set-env-vars="DBT_PROJECT=${PROJECT}"

  step "Erster Lauf"
  gcloud run jobs execute transform-kino --region "$REGION" --wait
  echo; echo "FERTIG transform"
}

schranke() {
  step "Test der Schranke: eine Execution mit KINO_TEST_FAIL=true. Erwartet: Job scheitert, marts unverändert"
  bq query --quiet --use_legacy_sql=false --location="$REGION" \
    'SELECT table_id, last_modified_time FROM marts.__TABLES__ ORDER BY 1' > /tmp/marts_vorher.txt 2>/dev/null || true
  if gcloud run jobs execute transform-kino --region "$REGION" --wait --update-env-vars=KINO_TEST_FAIL=true; then
    echo "UNERWARTET: der Job ist durchgelaufen"
  else
    echo "Wie erwartet gescheitert."
  fi
  bq query --quiet --use_legacy_sql=false --location="$REGION" \
    'SELECT table_id, last_modified_time FROM marts.__TABLES__ ORDER BY 1' > /tmp/marts_nachher.txt 2>/dev/null || true
  if diff -q /tmp/marts_vorher.txt /tmp/marts_nachher.txt >/dev/null; then
    echo "marts unverändert: keine Tabelle neu geschrieben."
  else
    echo "ACHTUNG: marts hat sich verändert"; diff /tmp/marts_vorher.txt /tmp/marts_nachher.txt || true
  fi
  echo; echo "FERTIG schranke"
}

workflow() {
  step "Service-Konto workflow-sa mit den Rechten aus dem Tutorial"
  create_sa workflow-sa "Workflow kino-pipeline"
  for job in ingest-kino transform-kino; do
    gcloud run jobs add-iam-policy-binding "$job" --region="$REGION" \
      --member="serviceAccount:${WORKFLOW_SA}" --role=roles/run.invoker >/dev/null
  done
  for role in roles/run.viewer roles/logging.logWriter; do
    gcloud projects add-iam-policy-binding "$PROJECT" --member="serviceAccount:${WORKFLOW_SA}" \
      --role="$role" --condition=None --quiet >/dev/null
  done
  # Den Scan starten und sein Ergebnis lesen darf workflow-sa nur bei diesem einen Scan.
  gcloud dataplex datascans get-iam-policy pos-quality --location="$REGION" --format=json > /tmp/scan-policy.json
  python3 - "$WORKFLOW_SA" <<'EOF'
import json, sys
member = f"serviceAccount:{sys.argv[1]}"
policy = json.load(open("/tmp/scan-policy.json"))
bindings = policy.setdefault("bindings", [])
binding = next((b for b in bindings if b["role"] == "roles/dataplex.dataScanEditor"), None)
if binding is None:
    bindings.append({"role": "roles/dataplex.dataScanEditor", "members": [member]})
elif member not in binding["members"]:
    binding["members"].append(member)
json.dump(policy, open("/tmp/scan-policy.json", "w"))
EOF
  gcloud dataplex datascans set-iam-policy pos-quality /tmp/scan-policy.json --location="$REGION" >/dev/null

  step "Workflow kino-pipeline deployen und einmal laufen lassen"
  sleep 60  # neue Rechte brauchen etwas Zeit, bis sie überall gelten (sonst AuthError im ersten Lauf)
  gcloud workflows deploy kino-pipeline --source=pipeline/workflow.yaml --location="$REGION" \
    --service-account="$WORKFLOW_SA" --call-log-level=log-all-calls
  gcloud workflows run kino-pipeline --location="$REGION"
  echo; echo "FERTIG workflow"
}

zeitplan() {
  step "Scheduler startet jeden Montag 07:00 den Workflow"
  gcloud projects add-iam-policy-binding "$PROJECT" --member="serviceAccount:${SCHEDULER_SA}" \
    --role=roles/workflows.invoker --condition=None --quiet >/dev/null
  gcloud scheduler jobs describe kino-pipeline-schedule --location="$REGION" >/dev/null 2>&1 \
    || gcloud scheduler jobs create http kino-pipeline-schedule --location="$REGION" \
      --schedule="0 7 * * 1" --time-zone="Europe/Zurich" \
      --uri="https://workflowexecutions.googleapis.com/v1/projects/${PROJECT}/locations/${REGION}/workflows/kino-pipeline/executions" \
      --http-method=POST --oauth-service-account-email="$SCHEDULER_SA"

  step "Der alte Zeitplan nur für den Ingest entfällt (der Workflow startet ihn jetzt)"
  gcloud scheduler jobs delete ingest-kino-schedule --location="$REGION" --quiet 2>/dev/null || true
  gcloud scheduler jobs list --location="$REGION"
  echo; echo "FERTIG zeitplan"
}

alarm() {
  local email="${1:?E-Mail-Adresse angeben}"
  step "E-Mail-Kanal und Alarmrichtlinie"
  local channel
  channel=$(gcloud beta monitoring channels list --filter="labels.email_address=\"${email}\"" --format='value(name)' | head -1)
  if [ -z "$channel" ]; then
    channel=$(gcloud beta monitoring channels create --display-name="E-Mail Kino-Pipeline" \
      --type=email --channel-labels="email_address=${email}" --format='value(name)')
  fi
  # Kanal-ID nur in der Kopie, nicht in der Datei im Repo.
  sed "s#CHANNEL_ID#${channel}#" pipeline/alert-policy.yaml > /tmp/alert-policy.yaml
  if ! gcloud alpha monitoring policies list --format='value(displayName)' | grep -qx "kino-pipeline fehlgeschlagen"; then
    gcloud alpha monitoring policies create --policy-from-file=/tmp/alert-policy.yaml
  fi

  step "Fehlschlag zum Test: Ingest mit einer Lieferung, die es nicht gibt (nur diese Execution)"
  gcloud run jobs execute ingest-kino --region "$REGION" --wait --update-env-vars=VERSION=19990101 \
    && echo "UNERWARTET: der Job ist durchgelaufen" || echo "Wie erwartet gescheitert. Die E-Mail kommt in etwa fünf Minuten."
  echo; echo "FERTIG alarm"
}

"${1:?Teil angeben}" "${@:2}"
