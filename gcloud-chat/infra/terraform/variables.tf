variable "project_id" {
  description = "GCP project ID to deploy into."
  type        = string
}

variable "region" {
  description = "Region for Cloud Run, Artifact Registry and the Vertex AI endpoint."
  type        = string
  default     = "us-central1"
}

variable "repository_id" {
  description = "Artifact Registry repository name for the chat container images."
  type        = string
  default     = "gcloud-chat"
}

variable "backend_image" {
  description = "Fully-qualified backend container image. Defaults to a placeholder so the first apply succeeds before you've built a real image; run infra/scripts/build_and_push.sh then re-apply."
  type        = string
  default     = "us-docker.pkg.dev/cloudrun/container/hello"
}

variable "frontend_image" {
  description = "Fully-qualified frontend container image. Same placeholder caveat as backend_image."
  type        = string
  default     = "us-docker.pkg.dev/cloudrun/container/hello"
}

variable "vertex_endpoint_id" {
  description = "Vertex AI Endpoint ID hosting the deployed Gemma model (output of infra/scripts/deploy_model_garden.sh). Leave empty until you've run that script."
  type        = string
  default     = ""
}

variable "allowed_origin" {
  description = "CORS origin allowed to call the backend API. Use the frontend's Cloud Run URL once known, or * while testing."
  type        = string
  default     = "*"
}

variable "allow_unauthenticated" {
  description = "Whether the Cloud Run services are publicly reachable without IAM auth. Set to false and use IAM/IAP for anything beyond a demo."
  type        = bool
  default     = true
}
