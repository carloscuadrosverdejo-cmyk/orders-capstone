variable "project_id" {
  type        = string
  description = "ID del proyecto de GCP"
}

variable "region" {
  type    = string
  default = "us-central1"
}

variable "db_password" {
  type        = string
  description = "Password del usuario de Postgres"
  sensitive   = true
}
