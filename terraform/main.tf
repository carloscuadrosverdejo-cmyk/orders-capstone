terraform {
  required_version = ">= 1.5"
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 6.0"
    }
  }
  # En produccion: backend remoto en GCS con locking (aqui lo dejamos local para el lab).
  # backend "gcs" { bucket = "<TU-BUCKET-STATE>"  prefix = "orders-capstone" }
}

provider "google" {
  project = var.project_id
  region  = var.region
}

# ---------- Cloud SQL (Postgres) ----------
resource "google_sql_database_instance" "orders" {
  name                = "orders-db"
  database_version    = "POSTGRES_15"
  region              = var.region
  deletion_protection = false # lab: permite destroy facil

  settings {
    tier              = "db-f1-micro"
    availability_type = "ZONAL" # lab: zonal. En prod critico: REGIONAL (HA)

    backup_configuration {
      enabled                        = true
      point_in_time_recovery_enabled = true # PITR
    }
    ip_configuration {
      ipv4_enabled = true # el micro se conecta via Cloud SQL Auth Proxy (Fase 5)
    }
  }
}

resource "google_sql_database" "orders" {
  name     = "orders"
  instance = google_sql_database_instance.orders.name
}

resource "google_sql_user" "orders" {
  name     = "orders"
  instance = google_sql_database_instance.orders.name
  password = var.db_password
}

# ---------- Pub/Sub ----------
resource "google_pubsub_topic" "order_created" {
  name = "order-created"
}

# Dead-letter topic: a donde van los mensajes "veneno" tras N intentos fallidos
resource "google_pubsub_topic" "order_created_dlq" {
  name = "order-created-dlq"
}

# Datos del proyecto (para el service agent de Pub/Sub)
data "google_project" "this" {}

resource "google_pubsub_subscription" "worker" {
  name                 = "order-created-worker"
  topic                = google_pubsub_topic.order_created.name
  ack_deadline_seconds = 20

  # Backoff entre reintentos (NO es el dead-letter)
  retry_policy {
    minimum_backoff = "10s"
    maximum_backoff = "600s"
  }

  # Dead-letter REAL: tras 5 intentos fallidos, el mensaje va al topic DLQ
  dead_letter_policy {
    dead_letter_topic     = google_pubsub_topic.order_created_dlq.id
    max_delivery_attempts = 5
  }
}

# GOTCHA: el service agent de Pub/Sub necesita permisos para mover mensajes al DLQ.
# Sin esto, el dead-letter falla en silencio.
resource "google_pubsub_topic_iam_member" "dlq_publisher" {
  topic  = google_pubsub_topic.order_created_dlq.name
  role   = "roles/pubsub.publisher"
  member = "serviceAccount:service-${data.google_project.this.number}@gcp-sa-pubsub.iam.gserviceaccount.com"
}

resource "google_pubsub_subscription_iam_member" "dlq_subscriber" {
  subscription = google_pubsub_subscription.worker.name
  role         = "roles/pubsub.subscriber"
  member       = "serviceAccount:service-${data.google_project.this.number}@gcp-sa-pubsub.iam.gserviceaccount.com"
}

# ---------- Service Account de los workloads (Workload Identity) ----------
resource "google_service_account" "orders" {
  account_id   = "orders-app"
  display_name = "Orders app workloads"
}

# Permisos minimos (least privilege)
locals {
  roles = [
    "roles/pubsub.publisher",  # la API publica
    "roles/pubsub.subscriber", # el worker consume
    "roles/cloudsql.client",   # conectar a Cloud SQL
    "roles/cloudtrace.agent",  # exportar trazas OTel a Cloud Trace
  ]
}

resource "google_project_iam_member" "orders" {
  for_each = toset(local.roles)
  project  = var.project_id
  role     = each.value
  member   = "serviceAccount:${google_service_account.orders.email}"
}
