output "db_connection_name" {
  description = "Para el Cloud SQL Auth Proxy (Fase 5)"
  value       = google_sql_database_instance.orders.connection_name
}

output "db_public_ip" {
  value = google_sql_database_instance.orders.public_ip_address
}

output "service_account" {
  description = "SA de los workloads (Workload Identity)"
  value       = google_service_account.orders.email
}

output "topic" {
  value = google_pubsub_topic.order_created.name
}

output "subscription" {
  value = google_pubsub_subscription.worker.name
}

output "cluster_name" {
  value = google_container_cluster.primary.name
}

output "cluster_location" {
  value = google_container_cluster.primary.location
}
