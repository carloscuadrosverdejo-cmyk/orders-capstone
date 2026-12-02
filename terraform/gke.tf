# ---------- GKE cluster (con Workload Identity habilitado) ----------
resource "google_container_cluster" "primary" {
  name                = "orders-cluster"
  location            = var.zone # zonal (1 nodo) para abaratar el lab
  initial_node_count  = 1
  deletion_protection = false

  # Habilita Workload Identity: la clave para el "secretless" (KSA <-> GSA)
  workload_identity_config {
    workload_pool = "${var.project_id}.svc.id.goog"
  }

  node_config {
    machine_type = "e2-small"
    oauth_scopes = ["https://www.googleapis.com/auth/cloud-platform"]
  }
}

# Vincula la GSA (orders-app) con la KSA (namespace 'orders', SA 'orders-ksa').
# Esto permite que los pods actuen como la GSA SIN una JSON key.
resource "google_service_account_iam_member" "wi_binding" {
  service_account_id = google_service_account.orders.name
  role               = "roles/iam.workloadIdentityUser"
  member             = "serviceAccount:${var.project_id}.svc.id.goog[orders/orders-ksa]"
}
