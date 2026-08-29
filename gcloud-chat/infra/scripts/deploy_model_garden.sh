#!/usr/bin/env bash
# Deploys a Gemma model from Vertex AI Model Garden to a Vertex AI Endpoint
# with a GPU-backed instance. Prints the resulting ENDPOINT_ID for use in
# terraform.tfvars / backend/.env.
#
# NOTE: the GA one-click deploy model IDs and CLI flags evolve with the
# Model Garden catalog. Verify the current model ID and recommended
# machine/accelerator type in the Cloud Console (Vertex AI > Model Garden >
# Gemma > Deploy) or with `gcloud ai model-garden models list` before
# running this — the values below are a reasonable starting point, not a
# guarantee of what's current.
#
# Cost warning: this creates a GPU-backed endpoint that is billed while it
# is running, whether or not you're actively chatting with it. Use
# infra/scripts/cleanup.sh to tear it down when you're done.

set -euo pipefail

: "${PROJECT_ID:?Set PROJECT_ID}"
: "${REGION:=us-central1}"
: "${MODEL_ID:=google/gemma3@gemma-3-4b-it}"
: "${MACHINE_TYPE:=g2-standard-12}"
: "${ACCELERATOR_TYPE:=NVIDIA_L4}"
: "${ACCELERATOR_COUNT:=1}"
: "${ENDPOINT_DISPLAY_NAME:=gemma-chat-endpoint}"

gcloud config set project "$PROJECT_ID" >/dev/null

echo "Deploying $MODEL_ID to a new Vertex AI endpoint in $REGION..."
echo "(this can take 10-20 minutes while the GPU-backed endpoint spins up)"

gcloud ai model-garden models deploy \
  --model="$MODEL_ID" \
  --machine-type="$MACHINE_TYPE" \
  --accelerator-type="$ACCELERATOR_TYPE" \
  --accelerator-count="$ACCELERATOR_COUNT" \
  --region="$REGION" \
  --endpoint-display-name="$ENDPOINT_DISPLAY_NAME"

echo
echo "Deploy submitted. Once it finishes, find the endpoint ID with:"
echo "  gcloud ai endpoints list --region=$REGION --filter=\"displayName=$ENDPOINT_DISPLAY_NAME\""
echo
echo "Then set ENDPOINT_ID (backend/.env and infra/terraform/terraform.tfvars) to that value."
