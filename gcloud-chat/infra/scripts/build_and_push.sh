#!/usr/bin/env bash
# Builds and pushes the backend and frontend images to Artifact Registry.
# Run infra/terraform (once, to create the repo) before this, then run
# `terraform apply` again afterwards to point the Cloud Run services at the
# newly built images.

set -euo pipefail

: "${PROJECT_ID:?Set PROJECT_ID}"
: "${REGION:=us-central1}"
: "${REPOSITORY_ID:=gcloud-chat}"
: "${TAG:=latest}"

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
REGISTRY="${REGION}-docker.pkg.dev/${PROJECT_ID}/${REPOSITORY_ID}"

gcloud auth configure-docker "${REGION}-docker.pkg.dev" --quiet

echo "Building backend image..."
docker build -t "${REGISTRY}/backend:${TAG}" "$ROOT_DIR/backend"
docker push "${REGISTRY}/backend:${TAG}"

echo "Building frontend image..."
docker build -t "${REGISTRY}/frontend:${TAG}" "$ROOT_DIR/frontend"
docker push "${REGISTRY}/frontend:${TAG}"

echo
echo "Images pushed:"
echo "  backend_image  = ${REGISTRY}/backend:${TAG}"
echo "  frontend_image = ${REGISTRY}/frontend:${TAG}"
echo
echo "Set these in infra/terraform/terraform.tfvars and run 'terraform apply' again."
