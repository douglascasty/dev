#!/usr/bin/env bash
# Tears down the Vertex AI endpoint/model deployment created by
# deploy_model_garden.sh, so you stop being billed for the GPU instance.
# Cloud Run resources are managed by Terraform; use `terraform destroy` for those.

set -euo pipefail

: "${PROJECT_ID:?Set PROJECT_ID}"
: "${REGION:=us-central1}"
: "${ENDPOINT_ID:?Set ENDPOINT_ID (from deploy_model_garden.sh output)}"

gcloud config set project "$PROJECT_ID" >/dev/null

echo "Fetching deployed models on endpoint $ENDPOINT_ID..."
DEPLOYED_MODEL_IDS=$(gcloud ai endpoints describe "$ENDPOINT_ID" \
  --region="$REGION" \
  --format="value(deployedModels[].id)")

for id in $DEPLOYED_MODEL_IDS; do
  echo "Undeploying model $id from endpoint $ENDPOINT_ID..."
  gcloud ai endpoints undeploy-model "$ENDPOINT_ID" \
    --region="$REGION" \
    --deployed-model-id="$id" \
    --quiet
done

echo "Deleting endpoint $ENDPOINT_ID..."
gcloud ai endpoints delete "$ENDPOINT_ID" --region="$REGION" --quiet

echo "Done. Remember to run 'terraform destroy' in infra/terraform if you also want to remove Cloud Run/Artifact Registry resources."
