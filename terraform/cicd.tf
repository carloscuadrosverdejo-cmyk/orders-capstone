# ---------- CI/CD: GitHub Actions -> GCP SIN JSON key (Workload Identity Federation) ----------
# Esto es el "secretless" del ebook: GitHub se autentica con OIDC, no con una clave.

# 1. Pool de identidades para GitHub
resource "google_iam_workload_identity_pool" "github" {
  workload_identity_pool_id = "github-pool"
  display_name              = "GitHub Actions"
}

# 2. Provider OIDC que confia en los tokens de GitHub Actions
resource "google_iam_workload_identity_pool_provider" "github" {
  workload_identity_pool_id          = google_iam_workload_identity_pool.github.workload_identity_pool_id
  workload_identity_pool_provider_id = "github-provider"
  display_name                       = "GitHub OIDC"

  attribute_mapping = {
    "google.subject"       = "assertion.sub"
    "attribute.repository" = "assertion.repository"
  }
  # Condicion: SOLO tu repo puede autenticar (seguridad)
  attribute_condition = "assertion.repository == 'carloscuadrosverdejo-cmyk/orders-capstone'"

  oidc {
    issuer_uri = "https://token.actions.githubusercontent.com"
  }
}

# 3. Service Account que usara el CI
resource "google_service_account" "github_ci" {
  account_id   = "github-ci"
  display_name = "GitHub Actions CI"
}

# 4. Permisos del CI: subir imagenes + desplegar a GKE
resource "google_project_iam_member" "github_ci" {
  for_each = toset([
    "roles/artifactregistry.writer", # push de imagenes
    "roles/container.developer",     # deploy a GKE
    "roles/cloudbuild.builds.editor" # usar Cloud Build
  ])
  project = var.project_id
  role    = each.value
  member  = "serviceAccount:${google_service_account.github_ci.email}"
}

# 5. Cloud Build necesita permiso para subir a AR (su SA default)
resource "google_project_iam_member" "ci_sa_user" {
  project = var.project_id
  role    = "roles/iam.serviceAccountUser"
  member  = "serviceAccount:${google_service_account.github_ci.email}"
}

# 6. Vinculo: el repo de GitHub puede impersonar la SA del CI (sin key)
resource "google_service_account_iam_member" "github_ci_wif" {
  service_account_id = google_service_account.github_ci.name
  role               = "roles/iam.workloadIdentityUser"
  member             = "principalSet://iam.googleapis.com/${google_iam_workload_identity_pool.github.name}/attribute.repository/carloscuadrosverdejo-cmyk/orders-capstone"
}

output "wif_provider" {
  description = "Pega esto como variable WIF_PROVIDER en GitHub"
  value       = google_iam_workload_identity_pool_provider.github.name
}

output "github_ci_sa" {
  description = "Pega esto como variable GCP_SA en GitHub"
  value       = google_service_account.github_ci.email
}
